import 'package:hive/hive.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';

part "chatbot_room.g.dart";

@HiveType(typeId: 0)
class ChatbotRoom {
  @HiveField(0)
  List<ChatbotMsg> messages = [];
  @HiveField(1)
  int createdDatetime;
  @HiveField(2)
  String? listName;

  ChatbotRoom({required this.createdDatetime}) {
    messages.add(
      ChatbotMsg(
        sendDatetime: createdDatetime,
        content: "안녕하세요, 픽토리예요. 사진을 보내거나 촬영에 대해 물어보세요.",
        isMe: false,
        images: [],
        status: ChatbotStatus.intro,
      ),
    );
  }
}
