import 'package:shared_preferences/shared_preferences.dart';

/// 로그인 정보(토큰, 사용자 식별번호)를 기기에 저장하고 불러온다.
class AuthSession {
  AuthSession._();

  static final AuthSession _instance = AuthSession._();

  factory AuthSession() => _instance;

  static const _accessTokenKey = "access-token";
  static const _refreshTokenKey = "refresh-token";
  static const _ownerIdKey = "owner-id";

  String? accessToken;
  String? refreshToken;
  int? ownerId;

  bool get isLoggedIn => accessToken != null && refreshToken != null && ownerId != null;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    accessToken = preferences.getString(_accessTokenKey);
    refreshToken = preferences.getString(_refreshTokenKey);
    ownerId = preferences.getInt(_ownerIdKey);
  }

  Future<void> save({
    required String accessToken,
    required String refreshToken,
    int? ownerId,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.ownerId = ownerId ?? this.ownerId;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_accessTokenKey, accessToken);
    await preferences.setString(_refreshTokenKey, refreshToken);
    if (this.ownerId != null) await preferences.setInt(_ownerIdKey, this.ownerId!);
  }

  /// 로그인 정보만 지운다. 마커 표시 같은 화면 설정은 남긴다.
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
    ownerId = null;

    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_accessTokenKey);
    await preferences.remove(_refreshTokenKey);
    await preferences.remove(_ownerIdKey);
  }
}
