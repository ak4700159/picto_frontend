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
  SessionSocket({required this.currentLocation, required this.onSharedPhoto});

  /// 서버에 보낼 위치. 지도를 보고 있지 않거나 위치를 모르면 null
  final LatLng? Function() currentLocation;
  final void Function(Photo photo) onSharedPhoto;

  late final StompConnection _connection = StompConnection(
    path: "/session-scheduler",
    onConnect: _onConnect,
    onDisconnect: _stopTimer,
  );
  Timer? _timer;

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
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void onClose() {
    disconnectWebSocket();
    super.onClose();
  }
}
