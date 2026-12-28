import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/stomp_connection.dart';

/// 내 위치를 서버에 알리고, 근처에서 새로 공유된 사진을 받는다.
class SessionSocket extends GetxController {
  SessionSocket({
    required this.currentLocation,
    required this.onSharedPhoto,
    required this.onLocationSaved,
  });

  /// 서버에 보낼 위치. 지도를 보고 있지 않거나 위치를 모르면 null
  final LatLng? Function() currentLocation;
  final void Function(Photo photo) onSharedPhoto;

  /// 연결한 뒤 처음 보낸 위치를 서버가 저장했을 때. 서버는 저장한 위치로 주변 사진을 찾는다.
  final void Function() onLocationSaved;

  late final StompConnection _connection = StompConnection(
    path: "/session-scheduler",
    onConnect: _onConnect,
    onDisconnect: _stopTimer,
  );
  Timer? _timer;
  Timer? _savedTimer;

  void connectWebSocket() => _connection.activate();

  void disconnectWebSocket() {
    _stopTimer();
    _connection.deactivate();
  }

  void _onConnect() {
    _connection.client.subscribe(
      destination: '/session/${AuthSession().ownerId}',
      callback: (frame) => onSharedPhoto(Photo.fromJson(jsonDecode(frame.body!))),
    );
    _stopTimer();
    _sendLocation();
    _timer = Timer.periodic(
      const Duration(seconds: AppConfig.locationSendPeriod),
      (_) => _sendLocation(),
    );
  }

  void _sendLocation() {
    final location = currentLocation();
    if (location == null || !_connection.client.connected) return;
    _connection.client.send(
      destination: '/send/session/location',
      body: jsonEncode({"lat": location.latitude, "lng": location.longitude}),
    );
    // 서버는 저장했다고 답하지 않으므로, 저장할 시간을 잠시 준다.
    _savedTimer ??= Timer(const Duration(seconds: 1), onLocationSaved);
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _savedTimer?.cancel();
    _savedTimer = null;
  }

  @override
  void onClose() {
    disconnectWebSocket();
    super.onClose();
  }
}
