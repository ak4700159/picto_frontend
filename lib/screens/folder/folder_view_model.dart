import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_api.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_socket.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class FolderViewModel extends GetxController {
  // 폴더 식별번호 -> 폴더
  final RxMap<int, Folder> folders = <int, Folder>{}.obs;

  // 지금 보고 있는 폴더
  final Rxn<Folder> currentFolder = Rxn<Folder>();
  final RxList<Photo> currentPhotos = <Photo>[].obs;
  final RxBool isLoading = false.obs;

  // 지금 보고 있는 폴더의 채팅. 오래된 순서
  final RxList<ChatMsg> currentMsgList = <ChatMsg>[].obs;
  final RxBool isChatLoading = false.obs;

  // 이전 대화를 읽는 동안 새로 온 메시지의 수. 화면이 밀리지 않도록 맨 아래로 내려가면 보여준다.
  final RxInt unreadCount = 0.obs;
  final ScrollController chatScrollController = ScrollController();
  ChattingSocket? _chattingSocket;
  bool _hasOlderMessages = false;
  bool _isLoadingOlder = false;

  Folder? get defaultFolder =>
      folders.values.toList().firstWhereOrNull((folder) => folder.isDefault);

  @override
  void onInit() {
    super.onInit();
    chatScrollController.addListener(_onChatScroll);
  }

  @override
  void onClose() {
    disconnectChat();
    chatScrollController.dispose();
    super.onClose();
  }

  // ---------- 폴더 목록 ----------

  /// 폴더 목록과 내용을 서버와 맞춘다. 목록을 받지 못하면 DioException을 던지고 이전 목록을 그대로 둔다.
  Future<void> resetFolder() async {
    final latest = {
      for (final folder in await FolderManagerApi().getFolders()) folder.folderId: folder,
    };
    folders.removeWhere((folderId, _) => !latest.containsKey(folderId));
    latest.forEach((folderId, folder) => folders.putIfAbsent(folderId, () => folder));
    await Future.wait(folders.values.map((folder) => folder.update()));
    folders.refresh();
  }

  // 다른 계정으로 로그인할 때 이전 계정의 폴더를 모두 비운다.
  void clear() {
    disconnectChat();
    currentFolder.value = null;
    currentPhotos.clear();
    folders.clear();
  }

  // 폴더 하나를 서버와 맞춘다. 일부를 받지 못하면 false
  Future<bool> refreshFolder(Folder folder) async {
    final complete = await folder.update();
    _showPhotos(folder);
    folders.refresh();
    return complete;
  }

  // 폴더 삭제. 다른 사람이 만든 폴더라면 나간다.
  Future<void> removeFolder(Folder folder) async {
    await FolderManagerApi().removeFolder(folderId: folder.folderId);
    if (currentFolder.value == folder) {
      disconnectChat();
      currentFolder.value = null;
    }
    folders.remove(folder.folderId);
  }

  // 삭제한 사진을 모든 폴더에서 뺀다.
  void removePhoto(int photoId) {
    for (final folder in folders.values) {
      folder.removePhoto(photoId);
    }
    currentPhotos.removeWhere((photo) => photo.photoId == photoId);
    folders.refresh();
  }

  // ---------- 지금 보고 있는 폴더 ----------

  // 보고 있는 폴더를 바꾼다. 받아 둔 사진을 먼저 보여주고, 서버의 최신 내용으로 바꾼다.
  Future<void> changeFolder(Folder folder) async {
    disconnectChat();
    currentFolder.value = folder;
    _showPhotos(folder);
    isLoading.value = folder.photos.isEmpty;
    _connectChat(folder);

    final complete = await folder.update();
    // 불러오는 사이에 다른 폴더로 옮겼으면 그만둔다.
    if (currentFolder.value != folder) return;
    _showPhotos(folder);
    isLoading.value = false;
    folders.refresh();
    if (!complete) showErrorPopup("폴더 내용을 모두 불러오지 못했습니다. 아래로 당겨서 다시 시도해주세요.");
  }

  // 최근에 올린 사진부터 보여준다.
  void _showPhotos(Folder folder) {
    if (currentFolder.value != folder) return;
    currentPhotos.assignAll(folder.latestPhotos);
  }

  // ---------- 채팅 ----------

  void _connectChat(Folder folder) {
    currentMsgList.clear();
    unreadCount.value = 0;
    isChatLoading.value = true;
    _chattingSocket = ChattingSocket(
      folderId: folder.folderId,
      onConnect: () => _loadLatestMessages(folder),
      onMessage: _addMessage,
      onDelete: (chattingId) =>
          currentMsgList.removeWhere((message) => message.chattingId == chattingId),
      onError: showErrorPopup,
    )..connectWebSocket();
  }

  void disconnectChat() {
    _chattingSocket?.disconnectWebSocket();
    _chattingSocket = null;
    _hasOlderMessages = false;
    currentMsgList.clear();
  }

  void _addMessage(ChatMsg message) {
    if (currentMsgList.contains(message)) return;
    final isMine = message.userId == UserManagerApi().ownerId;
    if (isMine) {
      scrollToLatest();
    } else if (_isReadingOlder) {
      unreadCount.value++;
    }
    currentMsgList.add(message);
  }

  // 채팅에 연결될 때마다 최근 메시지를 받아, 연결이 끊긴 동안 바뀐 내용까지 맞춘다.
  Future<void> _loadLatestMessages(Folder folder) async {
    final lastId = currentMsgList.isEmpty ? 0 : currentMsgList.last.chattingId;
    try {
      final latest = await ChattingApi().getMessages(folderId: folder.folderId);
      if (currentFolder.value != folder) return;
      final isFull = latest.length == ChattingApi.pageSize;
      final firstId = latest.isEmpty ? 0 : latest.first.chattingId;
      // 끊긴 동안 한 번에 받을 수 없을 만큼 쌓였으면 사이가 비므로, 최근 메시지부터 다시 쌓는다.
      final hasGap = isFull && lastId < firstId;
      if (hasGap || lastId == 0) _hasOlderMessages = isFull;
      currentMsgList.assignAll([
        if (!hasGap) ...currentMsgList.where((message) => message.chattingId < firstId),
        ...latest,
        // 불러오는 사이에 도착한 메시지
        ...currentMsgList
            .where((message) => message.chattingId > lastId && !latest.contains(message)),
      ]);
    } on DioException {
      // 지금까지 받은 메시지를 그대로 보여준다. 다시 연결되면 또 불러온다.
    } finally {
      if (currentFolder.value == folder) isChatLoading.value = false;
    }
  }

  // 위로 끝까지 올리면 이전 메시지를 이어서 받는다.
  Future<void> _loadOlderMessages() async {
    final folder = currentFolder.value;
    if (folder == null || !_hasOlderMessages || _isLoadingOlder || currentMsgList.isEmpty) return;
    _isLoadingOlder = true;
    try {
      final firstId = currentMsgList.first.chattingId;
      final older = await ChattingApi().getMessages(folderId: folder.folderId, before: firstId);
      // 받는 사이에 폴더를 옮기거나 처음부터 다시 받았으면 버린다.
      if (currentFolder.value != folder || currentMsgList.firstOrNull?.chattingId != firstId) {
        return;
      }
      _hasOlderMessages = older.length == ChattingApi.pageSize;
      currentMsgList.insertAll(0, older);
    } on DioException {
      // 다시 스크롤하면 또 불러온다.
    } finally {
      _isLoadingOlder = false;
    }
  }

  // 채팅 목록은 아래에서 위로 쌓이므로, 위치가 0이면 맨 아래를 보고 있는 것이다.
  bool get _isReadingOlder => chatScrollController.hasClients && chatScrollController.offset > 80;

  void _onChatScroll() {
    if (!_isReadingOlder) unreadCount.value = 0;
    if (chatScrollController.position.extentAfter < 600) _loadOlderMessages();
  }

  // 채팅 전송. 연결되어 있지 않으면 false
  bool sendChatMsg(String content) => _chattingSocket?.sendChatMsg(content) ?? false;

  // 가장 최근 메시지로 이동
  void scrollToLatest() {
    unreadCount.value = 0;
    if (!chatScrollController.hasClients) return;
    chatScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // ---------- 사진 조회 ----------

  // 대표 사진으로 고를 수 있는 내 사진. 최근에 올린 사진부터
  Future<List<Photo>> getMyPhotos() async {
    final folder = defaultFolder;
    if (folder == null) return [];
    await folder.update();
    return folder.latestPhotos;
  }

  bool isPhotoInFolder({required int folderId, required int photoId}) =>
      folders[folderId]?.photos.any((photo) => photo.photoId == photoId) ?? false;

  Photo? getPhoto({required int photoId}) {
    for (final folder in folders.values) {
      final photo = folder.photos.firstWhereOrNull((photo) => photo.photoId == photoId);
      if (photo != null) return photo;
    }
    return null;
  }

  // 모든 폴더의 사진을 캘린더에 보여줄 형태로 바꾼다. 여러 폴더에 있는 사진은 하나로 합친다.
  Future<List<CalendarEvent>> convertCalendarEvent() async {
    await Future.wait(folders.values.map((folder) => folder.update()));
    final events = <int, CalendarEvent>{};
    for (final folder in folders.values) {
      for (final photo in folder.photos) {
        final event = events[photo.photoId];
        if (event != null) {
          event.folderNames.add(folder.displayName);
          continue;
        }
        events[photo.photoId] = CalendarEvent(
          photoId: photo.photoId,
          folderNames: [folder.displayName],
          accountName: folder.getUser(photo.userId!)?.accountName ?? "알 수 없음",
          uploadTime: photo.updateDatetime ?? 0,
          location: photo.location,
        );
      }
    }
    return events.values.toList();
  }
}
