import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

/// 로그인 토큰을 붙여 PICTO 웹소켓에 연결하고, 끊기면 5초 뒤에 다시 연결한다.
class StompConnection {
  StompConnection({
    required String path,
    required void Function() onConnect,
    void Function()? onDisconnect,
  }) {
    client = StompClient(
      config: StompConfig.sockJS(
        url: "${AppConfig.serverUrl}$path",
        reconnectDelay: const Duration(seconds: 5),
        connectionTimeout: const Duration(seconds: 10),
        stompConnectHeaders: _headers,
        beforeConnect: _prepareToken,
        onConnect: (_) => onConnect(),
        onWebSocketDone: () => onDisconnect?.call(),
        onStompError: (_) => _onRejected(),
      ),
    );
  }

  late final StompClient client;
  final Map<String, String> _headers = {};
  bool _tokenRejected = false;

  void activate() {
    if (!client.isActive) client.activate();
  }

  void deactivate() {
    if (client.isActive) client.deactivate();
  }

  Future<void> _prepareToken() async {
    if (_tokenRejected) {
      _tokenRejected = false;
      try {
        await AuthInterceptor.refresh();
      } catch (_) {
        // 서버에 닿지 못한 경우. 연결도 실패하므로 5초 뒤에 다시 시도한다.
      }
    }
    final token = AuthSession().accessToken;
    if (token == null) {
      deactivate();
    } else {
      _headers["Authorization"] = "Bearer $token";
    }
  }

  void _onRejected() {
    if (client.connected) {
      // 연결한 뒤에 거절되면 볼 권한이 없는 것이므로 다시 연결하지 않는다.
      deactivate();
    } else {
      _tokenRejected = true;
    }
  }
}
