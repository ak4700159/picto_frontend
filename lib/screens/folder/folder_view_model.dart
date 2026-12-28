import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_api.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_socket.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/popup.dart';

class FolderViewModel extends GetxController {
  // 폴더 식별번호 -> 폴더
  final RxMap<int, Folder> folders = <int, Folder>{}.obs;

  // 지금 보고 있는 폴더
  final Rxn<Folder> currentFolder = Rxn<Folder>();
  final RxList<PictoMarker> currentMarkers = <PictoMarker>[].obs;
  final RxList<ChatMsg> currentMsgList = <ChatMsg>[].obs;
  final RxBool loadingComplete = false.obs;
  final ScrollController chatScrollController = ScrollController();
  ChattingSocket? _chattingSocket;

  Folder? get defaultFolder =>
      folders.values.toList().firstWhereOrNull((folder) => folder.isDefault);

  @override
  void onInit() {
    super.onInit();
    ever(currentMsgList, (_) {
      // 맨 아래를 보고 있을 때만 새 메시지로 스크롤
      if (_isAtBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) => scrollToBottom());
      }
    });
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
    currentMarkers.clear();
    currentMsgList.clear();
    folders.clear();
  }

  // 폴더 하나를 서버와 맞춘다. 일부를 받지 못하면 false
  Future<bool> refreshFolder(Folder folder) async {
    final complete = await folder.update();
    if (currentFolder.value == folder) await _showPhotos(folder);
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
    currentMarkers.removeWhere((marker) => marker.photo.photoId == photoId);
    folders.refresh();
  }

  // ---------- 지금 보고 있는 폴더 ----------

  // 보고 있는 폴더를 바꾸고 사진과 채팅을 불러온다.
  Future<void> changeFolder(Folder folder) async {
    disconnectChat();
    currentFolder.value = folder;
    currentMarkers.clear();
    loadingComplete.value = false;

    final complete = await folder.update();
    await _showPhotos(folder);
    // 불러오는 사이에 다른 폴더로 옮겼으면 그만둔다.
    if (currentFolder.value != folder) return;
    _connectChat(folder);
    loadingComplete.value = true;
    if (!complete) showErrorPopup("폴더 내용을 모두 불러오지 못했습니다. 아래로 당겨서 다시 시도해주세요.");
  }

  Future<void> _showPhotos(Folder folder) async {
    await Future.wait([folder.downloadProfiles(), folder.downloadPhotos(scale: 0.5)]);
    if (currentFolder.value == folder) currentMarkers.assignAll(folder.markers);
  }

  // ---------- 채팅 ----------

  void _connectChat(Folder folder) {
    currentMsgList.assignAll(folder.messages);
    _chattingSocket = ChattingSocket(
      folderId: folder.folderId,
      onConnect: () => _reloadMessages(folder),
      onMessage: (message) {
        if (!currentMsgList.contains(message)) _setMessages(folder, [...currentMsgList, message]);
      },
      onDelete: (chattingId) => _setMessages(
        folder,
        currentMsgList.where((message) => message.chattingId != chattingId).toList(),
      ),
      onError: showErrorPopup,
    )..connectWebSocket();
  }

  void disconnectChat() {
    _chattingSocket?.disconnectWebSocket();
    _chattingSocket = null;
  }

  // 연결이 끊긴 동안 온 메시지까지 다시 불러온다.
  Future<void> _reloadMessages(Folder folder) async {
    try {
      final messages = await ChattingApi().getMessagesByFolderId(folderId: folder.folderId);
      if (currentFolder.value != folder) return;
      // 불러오는 사이에 소켓으로 먼저 도착한 메시지는 남긴다.
      final lastId = messages.isEmpty ? 0 : messages.last.chattingId;
      _setMessages(folder, [
        ...messages,
        ...currentMsgList.where((message) => message.chattingId > lastId),
      ]);
    } on DioException {
      // 지금까지 받은 메시지를 그대로 보여준다. 다시 연결되면 또 불러온다.
    }
  }

  void _setMessages(Folder folder, List<ChatMsg> messages) {
    folder.messages = messages;
    currentMsgList.assignAll(messages);
  }

  // 채팅 전송. 연결되어 있지 않으면 false
  bool sendChatMsg(String content) => _chattingSocket?.sendChatMsg(content) ?? false;

  // 최하단으로 스크롤 이동
  void scrollToBottom() {
    if (chatScrollController.hasClients) {
      chatScrollController.animateTo(
        chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  bool get _isAtBottom {
    if (!chatScrollController.hasClients) return false;
    final position = chatScrollController.position;
    return (position.maxScrollExtent - position.pixels).abs() < 50; // 여유값 50px
  }

  // 메시지를 날짜별로 묶는다. 날짜는 오래된 순서
  Map<String, List<ChatMsg>> groupMessagesByDay() {
    final messages = [...currentMsgList]..sort((a, b) => a.sendDatetime.compareTo(b.sendDatetime));
    final grouped = <String, List<ChatMsg>>{};
    for (final message in messages) {
      final date = DateTime.fromMillisecondsSinceEpoch(message.sendDatetime);
      final day = '${date.year}년 ${date.month.toString().padLeft(2, '0')}월 '
          '${date.day.toString().padLeft(2, '0')}일 ${getKoreanWeekday(date.weekday)}';
      grouped.putIfAbsent(day, () => []).add(message);
    }
    return grouped;
  }

  // 폴더에서 나간 사용자이거나 프로필 사진이 없으면 null
  Uint8List? getOtherProfilePhoto({required int userId}) =>
      currentFolder.value?.getUser(userId)?.userProfileData;

  // ---------- 사진 조회 ----------

  // 프로필 사진으로 고를 수 있는 내 사진
  Future<List<PictoMarker>> getMyPhotos() async {
    final folder = defaultFolder;
    if (folder == null) return [];
    await folder.update();
    await folder.downloadPhotos(scale: 0.4);
    return folder.markers;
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
          event.folderNames.add(folder.name);
          continue;
        }
        events[photo.photoId] = CalendarEvent(
          photoId: photo.photoId,
          folderNames: [folder.name],
          accountName: folder.getUser(photo.userId!)?.accountName ?? "알 수 없음",
          uploadTime: photo.updateDatetime ?? 0,
          location: photo.location,
        );
      }
    }
    return events.values.toList();
  }
}
