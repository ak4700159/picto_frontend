import 'dart:convert';

import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/services/stomp_connection.dart';

/// 폴더 채팅방 하나와의 연결
class ChattingSocket {
  ChattingSocket({
    required this.folderId,
    required this.onConnect,
    required this.onMessage,
    required this.onDelete,
    required this.onError,
  });

  final int folderId;
  final void Function() onConnect;
  final void Function(ChatMsg message) onMessage;
  final void Function(int chattingId) onDelete;
  final void Function(String reason) onError;

  late final StompConnection _connection = StompConnection(
    path: "/ws-connect",
    onConnect: _onConnect,
  );

  bool get connected => _connection.client.connected;

  void connectWebSocket() => _connection.activate();

  void disconnectWebSocket() => _connection.deactivate();

  void _onConnect() {
    _connection.client.subscribe(
      destination: '/subscribe/chat.$folderId',
      callback: (frame) {
        final data = jsonDecode(frame.body!) as Map<String, dynamic>;
        final deletedId = data["deletedChattingId"];
        deletedId != null ? onDelete(deletedId) : onMessage(ChatMsg.fromJson(data));
      },
    );
    _connection.client.subscribe(
      destination: '/user/queue/errors',
      callback: (frame) => onError(jsonDecode(frame.body!)["error"]),
    );
    onConnect();
  }

  /// 채팅 전송. 연결되어 있지 않으면 false를 돌려준다.
  /// 보낸 메시지도 서버를 거쳐 [onMessage]로 돌아온다.
  bool sendChatMsg(String content) {
    if (!connected) return false;
    _connection.client.send(
      destination: '/publish/chat.$folderId',
      body: jsonEncode({"content": content}),
    );
    return true;
  }
}
