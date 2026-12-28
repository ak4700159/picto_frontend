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

/// 이전 메시지를 이어서 받을 수 있는지
enum OlderMessages {
  /// 첫 메시지까지 모두 받았다.
  none,

  /// 더 있다. 위로 끝까지 올리면 받는다.
  available,
  loading,

  /// 받지 못했다. 사용자가 다시 시도할 때까지 기다린다.
  failed,
}

/// 방금 받은 최근 메시지 [latest]를 가지고 있던 [current]와 합친다. 모두 오래된 순서이다.
///
/// [lastId]까지는 빠짐없이 받았고, 그 뒤의 메시지는 [latest]를 기다리는 사이에 따로 도착한 것이다.
/// [hasMore]는 [latest]보다 먼저 보낸 메시지가 서버에 더 있을 수 있다는 뜻이다.
/// 끊긴 동안 한 번에 받을 수 없을 만큼 쌓였으면 hasGap이 true이고, 사이가 비지 않도록 이전 메시지를 뺀다.
({List<ChatMsg> messages, bool hasGap}) mergeLatestMessages(
  List<ChatMsg> current,
  List<ChatMsg> latest, {
  required int lastId,
  required bool hasMore,
}) {
  final firstId = latest.firstOrNull?.chattingId ?? 0;
  final hasGap = hasMore && lastId < firstId;
  // 서버에 더 없으면 latest가 전부이므로, 그 앞의 메시지는 그동안 지워진 것이다.
  final keepsOlder = hasMore && !hasGap;
  final messages = {
    ...current.where(
        (message) => message.chattingId < firstId ? keepsOlder : message.chattingId > lastId),
    ...latest,
  }.toList()
    ..sort((a, b) => a.chattingId.compareTo(b.chattingId));
  return (messages: messages, hasGap: hasGap);
}

class FolderViewModel extends GetxController {
  // 폴더 식별번호 -> 폴더
  final RxMap<int, Folder> folders = <int, Folder>{}.obs;

  // 지금 보고 있는 폴더
  final Rxn<Folder> currentFolder = Rxn<Folder>();
  final RxList<Photo> currentPhotos = <Photo>[].obs;
  final RxBool isLoading = false.obs;
  // 보여줄 사진이 하나도 없는데, 받지 못해서 그런 것이다.
  final RxBool isPhotoFailed = false.obs;

  // 지금 보고 있는 폴더의 채팅. 오래된 순서
  final RxList<ChatMsg> currentMsgList = <ChatMsg>[].obs;
  final RxBool isChatLoading = false.obs;
  // 최근 메시지를 받지 못했다.
  final RxBool isChatFailed = false.obs;
  final Rx<OlderMessages> olderMessages = OlderMessages.none.obs;

  // 이전 대화를 읽는 동안 새로 온 메시지의 수. 화면이 밀리지 않도록 맨 아래로 내려가면 보여준다.
  final RxInt unreadCount = 0.obs;
  final ScrollController chatScrollController = ScrollController();
  ChattingSocket? _chattingSocket;

  // 빠짐없이 받은 마지막 메시지. 최근 메시지를 받는 동안과 받지 못했을 때만 있다.
  int? _syncedId;

  // 채팅을 보는 동안 지워진 메시지. 지워지기 전에 요청한 목록에 남아 있어도 되살아나지 않게 한다.
  final Set<int> _deletedIds = {};

  Folder? get defaultFolder =>
      folders.values.toList().firstWhereOrNull((folder) => folder.isDefault);

  @override
  void onInit() {
    super.onInit();
    chatScrollController.addListener(checkChatPosition);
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
    final ownerId = UserManagerApi().ownerId;
    final latest = {
      for (final folder in await FolderManagerApi().getFolders()) folder.folderId: folder,
    };
    // 받는 사이에 로그아웃했으면 버린다.
    if (UserManagerApi().ownerId != ownerId) return;
    folders.removeWhere((folderId, _) => !latest.containsKey(folderId));
    latest.forEach((folderId, folder) => folders.putIfAbsent(folderId, () => folder));
    await Future.wait(folders.values.map((folder) => folder.update()));
    folders.refresh();
  }

  // 다른 계정으로 로그인할 때 이전 계정의 폴더를 모두 비운다.
  void clear() {
    leaveFolder();
    _clearMessages();
    currentPhotos.clear();
    folders.clear();
  }

  // 폴더 하나를 서버와 맞춘다. 일부를 받지 못하면 false
  Future<bool> refreshFolder(Folder folder) async {
    final complete = await folder.update();
    _showPhotos(folder, complete: complete);
    folders.refresh();
    return complete;
  }

  // 폴더 삭제. 다른 사람이 만든 폴더라면 나간다.
  Future<void> removeFolder(Folder folder) async {
    await FolderManagerApi().removeFolder(folderId: folder.folderId);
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
    // 불러오는 사이에 나갔거나 다른 폴더로 옮겼으면 그만둔다.
    if (currentFolder.value != folder) return;
    _showPhotos(folder, complete: complete);
    isLoading.value = false;
    folders.refresh();
    if (!complete && !isPhotoFailed.value) {
      showErrorPopup("폴더 내용을 모두 불러오지 못했습니다. 아래로 당겨서 다시 시도해주세요.");
    }
  }

  // 폴더 화면에서 나간다.
  void leaveFolder() {
    disconnectChat();
    currentFolder.value = null;
  }

  // 최근에 올린 사진부터 보여준다.
  void _showPhotos(Folder folder, {bool complete = true}) {
    if (currentFolder.value != folder) return;
    currentPhotos.assignAll(folder.latestPhotos);
    isPhotoFailed.value = !complete && folder.photos.isEmpty;
  }

  // ---------- 채팅 ----------

  void _connectChat(Folder folder) {
    _clearMessages();
    isChatLoading.value = true;

    late final ChattingSocket socket;
    // 연결을 끊어도 서버가 확인해 줄 때까지는 이전 폴더의 메시지가 올 수 있다.
    bool isCurrent() => _chattingSocket == socket;
    socket = ChattingSocket(
      folderId: folder.folderId,
      onConnect: loadLatestMessages,
      onMessage: (message) {
        if (isCurrent()) _addMessage(message);
      },
      onDelete: (chattingId) {
        if (isCurrent()) _deleteMessage(chattingId);
      },
      onError: showErrorPopup,
    );
    _chattingSocket = socket..connectWebSocket();
  }

  void disconnectChat() {
    _chattingSocket?.disconnectWebSocket();
    _chattingSocket = null;
  }

  void _clearMessages() {
    currentMsgList.clear();
    unreadCount.value = 0;
    olderMessages.value = OlderMessages.none;
    isChatFailed.value = false;
    _syncedId = null;
    _deletedIds.clear();
  }

  /// 화면에 보여줄 메시지. 이전 대화를 읽는 동안 새로 온 것은 뺀다.
  List<ChatMsg> get visibleMessages =>
      currentMsgList.sublist(0, currentMsgList.length - unreadCount.value);

  void _addMessage(ChatMsg message) {
    if (currentMsgList.contains(message)) return;
    if (message.userId == UserManagerApi().ownerId) {
      scrollToLatest();
    } else if (_isReadingOlder) {
      unreadCount.value++;
    }
    // 여러 명이 거의 동시에 보내면 순서가 바뀌어 올 수 있다.
    final previous =
        currentMsgList.lastIndexWhere((other) => other.chattingId < message.chattingId);
    currentMsgList.insert(previous + 1, message);
  }

  void _deleteMessage(int chattingId) {
    _deletedIds.add(chattingId);
    final index = currentMsgList.indexWhere((message) => message.chattingId == chattingId);
    if (index < 0) return;
    if (index >= visibleMessages.length) unreadCount.value--;
    currentMsgList.removeAt(index);
  }

  Future<List<ChatMsg>> _getMessages(ChattingSocket socket, {int? before}) =>
      ChattingApi().getMessages(folderId: socket.folderId, before: before);

  Iterable<ChatMsg> _withoutDeleted(List<ChatMsg> messages) =>
      messages.where((message) => !_deletedIds.contains(message.chattingId));

  /// 최근 메시지를 받아, 연결이 끊긴 동안 바뀐 내용까지 맞춘다. 채팅에 연결될 때마다 부른다.
  Future<void> loadLatestMessages() async {
    final socket = _chattingSocket;
    if (socket == null) return;
    // 받지 못하고 다시 시도할 때는, 그 사이에 새 메시지가 왔더라도 처음에 가지고 있던 데서 이어야 한다.
    final lastId = _syncedId ??= currentMsgList.lastOrNull?.chattingId ?? 0;
    isChatFailed.value = false;
    isChatLoading.value = currentMsgList.isEmpty;
    try {
      final page = await _getMessages(socket);
      // 받는 사이에 다른 폴더로 옮겼으면 버린다.
      if (_chattingSocket != socket) return;
      _syncedId = null;
      _showLatestMessages(
        _withoutDeleted(page).toList(),
        lastId: lastId,
        hasMore: page.length == ChattingApi.pageSize,
      );
    } on DioException {
      if (_chattingSocket == socket) isChatFailed.value = true;
    } finally {
      if (_chattingSocket == socket) isChatLoading.value = false;
    }
  }

  void _showLatestMessages(List<ChatMsg> latest, {required int lastId, required bool hasMore}) {
    final (:messages, :hasGap) =
        mergeLatestMessages(currentMsgList, latest, lastId: lastId, hasMore: hasMore);

    // 이전에 받아 둔 메시지가 앞에 남아 있으면, 그보다 앞에 더 있는지는 이미 알고 있다.
    final isRestarted = messages.firstOrNull == latest.firstOrNull;
    if (!hasMore) {
      olderMessages.value = OlderMessages.none;
    } else if (isRestarted && olderMessages.value != OlderMessages.loading) {
      olderMessages.value = OlderMessages.available;
    }

    final seenId = visibleMessages.lastOrNull?.chattingId ?? 0;
    currentMsgList.assignAll(messages);
    if (hasGap) {
      scrollToLatest();
    } else if (_isReadingOlder) {
      unreadCount.value = messages.where((message) => message.chattingId > seenId).length;
    }
  }

  /// 가지고 있는 첫 메시지보다 먼저 보낸 메시지를 받는다.
  Future<void> loadOlderMessages() async {
    final socket = _chattingSocket;
    final firstId = currentMsgList.firstOrNull?.chattingId;
    if (socket == null || firstId == null) return;
    if (olderMessages.value case OlderMessages.none || OlderMessages.loading) return;
    olderMessages.value = OlderMessages.loading;
    try {
      final older = await _getMessages(socket, before: firstId);
      if (_chattingSocket != socket) return;
      // 받는 사이에 최근 메시지부터 다시 쌓았으면 이어지지 않으므로 버린다.
      if (currentMsgList.firstOrNull?.chattingId != firstId) {
        olderMessages.value = OlderMessages.available;
        return;
      }
      olderMessages.value =
          older.length == ChattingApi.pageSize ? OlderMessages.available : OlderMessages.none;
      currentMsgList.insertAll(0, _withoutDeleted(older));
    } on DioException {
      if (_chattingSocket == socket) olderMessages.value = OlderMessages.failed;
    }
  }

  // 채팅 목록은 아래에서 위로 쌓이므로, 위치가 0이면 맨 아래를 보고 있는 것이다.
  bool get _isReadingOlder => chatScrollController.hasClients && chatScrollController.offset > 80;

  /// 스크롤하거나 목록이 바뀌면 부른다.
  void checkChatPosition() {
    if (!chatScrollController.hasClients) return;
    if (!_isReadingOlder) unreadCount.value = 0;
    if (olderMessages.value == OlderMessages.available &&
        chatScrollController.position.extentAfter < 600) {
      loadOlderMessages();
    }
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

  // 대표 사진으로 고를 수 있는 내 사진. 최근에 올린 사진부터. 받아 둔 사진도 없으면 오류를 던진다.
  Future<List<Photo>> getMyPhotos() async {
    final folder = defaultFolder;
    if (folder == null) return [];
    if (!await folder.update() && folder.photos.isEmpty) {
      throw Exception("내 사진을 불러오지 못했습니다.");
    }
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
  // 받아 둔 사진도 없으면 오류를 던진다.
  Future<List<CalendarEvent>> convertCalendarEvent() async {
    final results = await Future.wait(folders.values.map((folder) => folder.update()));
    if (results.contains(false) && folders.values.every((folder) => folder.photos.isEmpty)) {
      throw Exception("폴더의 사진을 불러오지 못했습니다.");
    }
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
