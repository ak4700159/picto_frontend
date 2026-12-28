import 'dart:collection';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:multi_image_picker_view/multi_image_picker_view.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/chatbot_room.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/chatbot_manager_service/chatbot_api.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/utils/picker.dart';
import 'package:picto_frontend/utils/popup.dart';

class ChatbotViewModel extends GetxController {
  final textEditorController = TextEditingController();
  final chatScrollController = ScrollController();
  final imagePickerController = MultiImagePickerController(
      maxImages: 2,
      // pickImages 함수 실행 시 해당 콜백 함수 작동
      picker: (int pickCount, Object? params) async {
        return await pickImagesUsingImagePicker(pickCount);
      });

  RxList<ImageFile> currentSelectedImages = <ImageFile>[].obs;
  RxList<ChatbotMsg> currentMessages = <ChatbotMsg>[].obs;
  Rxn<ChatbotRoom> currentRoom = Rxn();

  RxList<ChatbotRoom> chatbotRooms = <ChatbotRoom>[].obs;
  RxBool isSending = false.obs;
  RxBool isUp = false.obs;
  RxBool isDelete = false.obs;
  RxDouble opacity = 1.0.obs;
  late Box box;

  @override
  void onInit() async {
    super.onInit();
    ever(currentMessages, (_) {
      // 현재 메시지가 하단에 있을 때만 스크롤
      if (isAtBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          scrollToBottom();
        });
      }
    });
    box = await Hive.openBox('chatbot');
    chatbotRooms.value = box.values.whereType<ChatbotRoom>().toList();
  }

  @override
  void onClose() {
    textEditorController.dispose();
    chatScrollController.dispose();
    super.onClose();
    box.close();
  }

  // 채팅 전달 + 응답 처리
  Future<void> sendMsg(String content) async {
    final room = currentRoom.value;
    if (room == null || isSending.value) return;
    isSending.value = true;
    final waitingMsg = ChatbotMsg(
      sendDatetime: DateTime.now().millisecondsSinceEpoch,
      content: "",
      isMe: false,
      images: [],
      status: ChatbotStatus.sending,
    );

    try {
      final images = await Future.wait(
        currentSelectedImages
            .map((file) async => PhotoData(data: await File(file.path!).readAsBytes())),
      );
      // 선택한 사진을 비우고 사진 선택창을 내린다.
      imagePickerController.images = [];
      currentSelectedImages.clear();
      isUp.value = false;

      final myMsg = ChatbotMsg(
        sendDatetime: DateTime.now().millisecondsSinceEpoch,
        content: content,
        isMe: true,
        images: images,
        status: ChatbotStatus.isMe,
      );
      room.messages.add(myMsg);
      currentMessages.addAll([myMsg, waitingMsg]);

      final position = Get.find<GoogleMapViewModel>().positionOrDefault;
      final response = await ChatbotAPI().sendPrompt(
        query: content,
        images: images.map((image) => image.data).toList(),
        lat: position.latitude,
        lng: position.longitude,
      );
      final answer = ChatbotMsg(
        sendDatetime: DateTime.now().millisecondsSinceEpoch,
        // 첫 줄은 답변의 종류를 나타내는 두 글자(분석, 비교, 검색, 기타)
        content: response.response.replaceFirst(RegExp(r'^..\n'), ''),
        isMe: false,
        images: response.photos,
        status: _getStatusInResponse(response.response),
      );
      room.messages.add(answer);
      // 답을 기다리는 동안 다른 채팅방을 열었다면 화면에는 추가하지 않는다.
      if (currentRoom.value == room) currentMessages.add(answer);
      await box.put(room.createdDatetime.toString(), room);
    } catch (e) {
      showErrorPopup(errorMessage(e, "픽토리가 답하지 못했습니다. 잠시 후 다시 시도해주세요."));
    } finally {
      currentMessages.remove(waitingMsg);
      isSending.value = false;
    }
  }

  ChatbotStatus _getStatusInResponse(String result) {
    if (result.contains("분석")) {
      return ChatbotStatus.analysis;
    } else if (result.contains("비교")) {
      return ChatbotStatus.compare;
    } else if (result.contains("검색")) {
      return ChatbotStatus.recommend;
    }
    return ChatbotStatus.intro;
  }

  // 채팅방 선택
  void selectChatRoom(int createdDatetime) {
    for (var room in chatbotRooms) {
      if (room.createdDatetime == createdDatetime) {
        currentMessages.clear();
        currentSelectedImages.clear();
        currentMessages.addAll(room.messages);
        currentRoom.value = room;
        return;
      }
    }
  }

  // 채팅방 추가
  void addChatbotRoom() {
    final newRoom = ChatbotRoom(createdDatetime: DateTime.now().millisecondsSinceEpoch);
    box.put(newRoom.createdDatetime.toString(), newRoom);
    chatbotRooms.add(newRoom);
  }

  // 채팅방 삭제
  void removeChatbotRoom(int createdDatetime) {
    chatbotRooms.removeWhere((room) => room.createdDatetime == createdDatetime);
    box.delete(createdDatetime.toString());
  }

  void toggleIsUp() {
    isUp.value = !isUp.value;
  }

  void toggleIsDelete() {
    isDelete.value = !isDelete.value;
  }

  // 최하단으로 스크롤 이동
  void scrollToBottom() {
    if (chatScrollController.hasClients) {
      chatScrollController.animateTo(
        chatScrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  // 현재 스크롤이 하단에 잇는지 확인
  bool get isAtBottom {
    if (!chatScrollController.hasClients) return false;
    final max = chatScrollController.position.maxScrollExtent;
    final current = chatScrollController.offset;
    return (max - current).abs() < 50; // 여유값 50px
  }

  // 월별로 그룹핑
  Map<String, List<ChatbotRoom>> groupChatbotRoomsByMonth() {
    Map<String, List<ChatbotRoom>> grouped = {};

    for (var room in chatbotRooms) {
      DateTime created = DateTime.fromMillisecondsSinceEpoch(room.createdDatetime);
      String monthKey = '${created.year}년 ${created.month.toString().padLeft(2, '0')}월';
      grouped.putIfAbsent(monthKey, () => []);
      grouped[monthKey]!.add(room);
    }

    // 🔽 날짜 기준 내림차순으로 키 정렬
    var sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a)); // 최신 순
    LinkedHashMap<String, List<ChatbotRoom>> sortedMap = LinkedHashMap.fromIterable(
      sortedKeys,
      key: (k) => k,
      value: (k) => grouped[k]!,
    );
    return sortedMap;
  }

  // 챗봇이 찾아 준 사진 열기
  Future<void> selectOtherPhoto(int photoId) async {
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
