import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/services/api_client.dart';

class ChattingApi {
  ChattingApi._();

  static final ChattingApi _handler = ChattingApi._();

  factory ChattingApi() => _handler;

  final _dio = createPictoDio();

  // 폴더의 채팅 내역 조회
  Future<List<ChatMsg>> getMessagesByFolderId({required int folderId}) async {
    final response = await _dio.get('/chat/folder/$folderId');
    return (response.data as List).map((json) => ChatMsg.fromJson(json)).toList();
  }
}
