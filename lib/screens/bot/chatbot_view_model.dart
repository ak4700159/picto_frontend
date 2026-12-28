import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/chatbot_room.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/login/account_box.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/chatbot_manager_service/chatbot_api.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/utils/picker.dart';
import 'package:picto_frontend/utils/popup.dart';

extension ChatbotRoomState on ChatbotRoom {
  int get lastDatetime => messages.lastOrNull?.sendDatetime ?? createdDatetime;

  /// 픽토리의 첫인사만 있는 방
  bool get isNew => messages.length <= 1;

  /// 마지막 말이 내 질문이다. 답을 기다리는 중이 아니라면 답을 받지 못한 것이다.
  bool get isUnanswered => messages.lastOrNull?.isMe ?? false;
}

class ChatbotViewModel extends GetxController {
  /// 챗봇 서버가 한 번에 받는 사진의 수
  static const maxPhotos = 2;

  final textEditorController = TextEditingController();
  final chatScrollController = ScrollController();

  final chatbotRooms = <ChatbotRoom>[].obs;
  final currentRoom = Rxn<ChatbotRoom>();

  // 입력칸에 붙여 둔 사진
  final attachments = <PhotoData>[].obs;

  // 답을 기다리는 방. 질문은 한 번에 하나만 보낸다.
  final waitingRoom = Rxn<ChatbotRoom>();

  // 지금 방에서 답을 받지 못한 이유
  final failure = RxnString();

  // 방 목록에서 지울 방을 고르는 중
  final isDelete = false.obs;

  // 로그인한 계정의 대화를 저장하는 상자
  Box? _box;

  /// 로그인한 계정의 대화를 불러온다.
  Future<void> load() async {
    final box = _box = await openAccountBox('chatbot');
    chatbotRooms.value = box.values.whereType<ChatbotRoom>().toList();
  }

  /// 로그아웃할 때 모두 비운다. [deleteSaved]를 켜면 기기에 저장한 대화도 지운다.
  void clear({bool deleteSaved = false}) {
    deleteSaved ? _box?.deleteFromDisk() : _box?.close();
    _box = null;
    chatbotRooms.clear();
    waitingRoom.value = null;
    isDelete.value = false;
    _changeRoom(null);
  }

  @override
  void onClose() {
    textEditorController.dispose();
    chatScrollController.dispose();
    super.onClose();
    _box?.close();
  }

  // 새 방은 첫 질문을 보낼 때 목록에 남긴다.
  void startChat() {
    openRoom(ChatbotRoom(createdDatetime: DateTime.now().millisecondsSinceEpoch));
  }

  void openRoom(ChatbotRoom room) {
    if (currentRoom.value != room) _changeRoom(room);
    Get.toNamed('/chatbot');
  }

  void _changeRoom(ChatbotRoom? room) {
    textEditorController.clear();
    attachments.clear();
    failure.value = null;
    currentRoom.value = room;
  }

  void removeRoom(ChatbotRoom room) {
    chatbotRooms.remove(room);
    _box?.delete(room.createdDatetime.toString());
    if (chatbotRooms.isEmpty) isDelete.value = false;
  }

  // 질문을 보내고 답을 기다린다. 입력칸에 붙인 사진도 함께 보낸다.
  Future<void> sendMsg(String content) async {
    final room = currentRoom.value;
    if (room == null || waitingRoom.value != null || content.trim().isEmpty) return;
    room.messages.add(ChatbotMsg(
      sendDatetime: DateTime.now().millisecondsSinceEpoch,
      content: content,
      isMe: true,
      images: attachments.toList(),
      status: ChatbotStatus.isMe,
    ));
    if (!chatbotRooms.contains(room)) chatbotRooms.add(room);
    textEditorController.clear();
    attachments.clear();
    // 목록이 거꾸로 쌓이므로 0이 맨 아래다.
    if (chatScrollController.hasClients) chatScrollController.jumpTo(0);
    await _requestAnswer(room);
  }

  // 답을 받지 못한 마지막 질문을 다시 보낸다.
  Future<void> retry() async {
    final room = currentRoom.value;
    if (room == null || waitingRoom.value != null || !room.isUnanswered) return;
    await _requestAnswer(room);
  }

  Future<void> _requestAnswer(ChatbotRoom room) async {
    final question = room.messages.last;
    waitingRoom.value = room;
    failure.value = null;
    _saveRoom(room);
    try {
      final position = Get.find<GoogleMapViewModel>().positionOrDefault;
      final response = await ChatbotAPI().sendPrompt(
        query: question.content,
        images: question.images.map((image) => image.data).toList(),
        lat: position.latitude,
        lng: position.longitude,
      );
      room.messages.add(ChatbotMsg(
        sendDatetime: DateTime.now().millisecondsSinceEpoch,
        // 첫 줄은 답변의 종류를 나타내는 두 글자(분석, 비교, 검색, 기타)
        content: response.response.replaceFirst(RegExp(r'^..\n'), ''),
        isMe: false,
        images: response.photos,
        status: statusOf(response.response),
      ));
    } catch (e) {
      // 기다리는 동안 다른 방을 열었다면 그 방에 이유를 보여주지 않는다.
      if (currentRoom.value == room) {
        failure.value = _failureText(e);
      }
    } finally {
      // 기다리는 동안 로그아웃하고 다른 계정으로 물어봤을 수 있다.
      if (waitingRoom.value == room) waitingRoom.value = null;
      _saveRoom(room);
    }
  }

  // 대화 화면에 보여줄 이유. 서버가 알려 준 이유가 있으면 그대로 보여준다.
  static String _failureText(Object error) {
    return switch (error is DioException ? error.type : null) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout =>
        "네트워크 연결을 확인하고 다시 시도해주세요.",
      DioExceptionType.receiveTimeout => "답이 늦어지고 있어요. 잠시 후 다시 시도해주세요.",
      _ => errorMessage(error, "픽토리에 잠시 문제가 생겼어요."),
    };
  }

  void _saveRoom(ChatbotRoom room) {
    // 답을 기다리는 동안 지운 방을 되살리지 않는다.
    if (!chatbotRooms.contains(room)) return;
    _box?.put(room.createdDatetime.toString(), room);
    chatbotRooms.refresh();
    if (currentRoom.value == room) currentRoom.refresh();
  }

  /// 답변의 종류. 첫 줄에 적혀 있지 않으면 본문에 나오는 말로 짐작한다.
  static ChatbotStatus statusOf(String response) {
    return switch (response.split('\n').first.trim()) {
      "분석" => ChatbotStatus.analysis,
      "비교" => ChatbotStatus.compare,
      "검색" => ChatbotStatus.recommend,
      "기타" => ChatbotStatus.intro,
      _ when response.contains("분석") => ChatbotStatus.analysis,
      _ when response.contains("비교") => ChatbotStatus.compare,
      _ when response.contains("검색") => ChatbotStatus.recommend,
      _ => ChatbotStatus.intro,
    };
  }

  // 사진첩에서 골라 [count]장까지 입력칸에 붙인다. [prompt]를 주면 다 채웠을 때 질문도 적어 둔다.
  Future<void> attachPhotos({String? prompt, int count = maxPhotos}) async {
    final rest = count - attachments.length;
    if (rest <= 0) return;
    try {
      final files = await pickPhotos(rest);
      if (files.isEmpty) return;
      attachments.addAll(await Future.wait(
        // 여러 장을 고를 때 장수 제한을 지키지 않는 기기가 있다.
        files.take(rest).map((file) async => PhotoData(data: await file.readAsBytes())),
      ));
      if (prompt != null && attachments.length == count) textEditorController.text = prompt;
    } catch (e) {
      showErrorPopup("사진을 불러오지 못했습니다.");
    }
  }

  void reorderAttachments(int from, int to) {
    final photo = attachments.removeAt(from);
    attachments.insert(to > from ? to - 1 : to, photo);
  }

  /// 마지막으로 대화한 달마다 묶은 방. 최근에 대화한 방이 앞에 온다.
  Map<String, List<ChatbotRoom>> groupChatbotRoomsByMonth() {
    final rooms = chatbotRooms.toList()..sort((a, b) => b.lastDatetime.compareTo(a.lastDatetime));
    final grouped = <String, List<ChatbotRoom>>{};
    for (final room in rooms) {
      final date = DateTime.fromMillisecondsSinceEpoch(room.lastDatetime);
      grouped.putIfAbsent("${date.year}년 ${date.month}월", () => []).add(room);
    }
    return grouped;
  }

  // 대화에 나온 사진을 크게 본다. 픽토리가 찾아 준 사진은 상세 화면으로 연다.
  Future<void> openChatPhoto(PhotoData image) async {
    final photoId = image.photoId;
    if (photoId == null) {
      Get.toNamed('/comfyui/photo', arguments: {"data": image.data});
      return;
    }
    try {
      final photo = await PhotoManagerApi().getPhoto(photoId: photoId);
      if (photo == null) {
        showErrorPopup("삭제되었거나 볼 수 없는 사진입니다.");
      } else {
        await openPhoto(photo);
      }
    } catch (e) {
      showErrorPopup(errorMessage(e, "사진 정보를 불러오지 못했습니다."));
    }
  }
}
