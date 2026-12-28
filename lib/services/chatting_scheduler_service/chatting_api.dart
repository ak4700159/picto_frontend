import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/services/api_client.dart';

class ChattingApi {
  ChattingApi._();

  static final ChattingApi _handler = ChattingApi._();

  factory ChattingApi() => _handler;

  final _dio = createPictoDio();

  /// 한 번에 받는 메시지의 개수
  static const pageSize = 50;

  // 폴더의 최근 메시지 조회. before를 주면 그 메시지보다 먼저 보낸 메시지를 받는다. 오래된 순서
  Future<List<ChatMsg>> getMessages({required int folderId, int? before}) async {
    final response = await _dio.get(
      '/chat/folder/$folderId',
      queryParameters: {"size": pageSize, if (before != null) "before": before},
    );
    return (response.data as List).map((json) => ChatMsg.fromJson(json)).toList();
  }
}
