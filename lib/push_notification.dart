import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';

/// 공유 폴더 초대를 알리는 푸시 알림
///
/// Firebase 설정(google-services.json)이 없으면 푸시 알림만 꺼지고 앱은 그대로 동작한다.
class PushNotification {
  static const _channel = AndroidNotificationChannel(
    'high_importance_channel', // AndroidManifest.xml에 적은 채널과 같아야 한다.
    '초대 알림', // 설정에 보일 채널명
    description: '공유 폴더에 초대받으면 알려 줍니다.', // 설정에 보일 채널 설명
    importance: Importance.max,
  );
  static final _localNotifications = FlutterLocalNotificationsPlugin();

  static bool _enabled = false;

  // 로그인하고 지도까지 열린 뒤에만 초대 화면을 열 수 있다.
  static bool _appReady = false;
  static bool _hasPendingInvitation = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
    } catch (_) {
      return;
    }
    _enabled = true;

    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (_) => _openInvitations(),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 앱을 보고 있을 때 온 알림은 직접 띄워야 한다.
    FirebaseMessaging.onMessage.listen(_show);
    // 백그라운드에 있던 앱을 알림을 눌러서 연 경우
    FirebaseMessaging.onMessageOpenedApp.listen((_) => _openInvitations());
    // 꺼져 있던 앱을 알림을 눌러서 연 경우
    if (await FirebaseMessaging.instance.getInitialMessage() != null) _openInvitations();
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      if (AuthSession().isLoggedIn) FolderManagerApi().saveFcmToken(token).ignore();
    });
  }

  /// 로그인해서 지도가 열리면 부른다. 이 기기로 알림을 받고, 기다리던 초대가 있으면 보여준다.
  static Future<void> onAppReady() async {
    _appReady = true;
    if (_hasPendingInvitation) _openInvitations();
    if (!_enabled) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await FolderManagerApi().saveFcmToken(token);
    } catch (_) {
      // 알림을 못 받아도 앱의 다른 기능은 쓸 수 있다.
    }
  }

  /// 로그아웃하면 더는 이 기기로 알림을 보내지 않게 한다.
  static Future<void> unregister() async {
    if (!_enabled) return;
    try {
      await FolderManagerApi().saveFcmToken("").timeout(const Duration(seconds: 3));
    } catch (_) {
      // 서버에 닿지 못해도 로그아웃은 할 수 있어야 한다.
    }
  }

  static void onLeave() => _appReady = false;

  static void _openInvitations() {
    _hasPendingInvitation = !_appReady;
    if (_appReady) Get.toNamed("/folder/invite");
  }

  static Future<void> _show(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      0,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }
}
