import 'package:dio/dio.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/services/auth_session.dart';

/// PICTO 서버와 통신하는 Dio를 만든다. 모든 요청에 로그인 토큰을 붙이고,
/// 토큰이 만료되었으면 새로 받아서 같은 요청을 한 번 더 보낸다.
Dio createPictoDio({Duration timeout = const Duration(seconds: 10)}) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConfig.serverUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: timeout,
    contentType: Headers.jsonContentType,
  ));
  dio.interceptors.add(AuthInterceptor(dio));
  return dio;
}

/// 로그인하지 않고 보내는 요청(가입, 로그인 등)에 붙이는 옵션
final Options withoutAuth = Options(extra: {AuthInterceptor.skipKey: true});

/// 서버가 알려 준 오류 문구를 꺼낸다. 문구가 없으면 [fallback]을 돌려준다.
String errorMessage(Object error, String fallback) {
  if (error is! DioException) return fallback;
  final data = error.response?.data;
  if (data is Map && data["error"] is String) return data["error"];
  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout =>
      "서버에 연결할 수 없습니다. 네트워크와 서버 상태를 확인해주세요.",
    DioExceptionType.receiveTimeout ||
    DioExceptionType.sendTimeout =>
      "서버 응답이 늦어지고 있습니다. 잠시 후 다시 시도해주세요.",
    _ => fallback,
  };
}

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio);

  static const skipKey = "withoutAuth";
  static const _retriedKey = "retried";

  /// 다시 로그인해야 할 때 호출된다. 화면 이동은 main.dart에서 정한다.
  static void Function()? onSessionExpired;

  /// 여러 요청이 한꺼번에 401을 받아도 토큰 재발급은 한 번만 한다.
  static Future<bool>? _refreshing;

  final Dio _dio;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = AuthSession().accessToken;
    if (options.extra[skipKey] != true && token != null) {
      options.headers["Authorization"] = "Bearer $token";
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        request.extra[skipKey] == true ||
        request.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    try {
      // 이 요청을 보낸 뒤에 다른 요청이 이미 토큰을 바꿨다면 재발급은 건너뛴다.
      final alreadyRefreshed =
          request.headers["Authorization"] != "Bearer ${AuthSession().accessToken}";
      if (!alreadyRefreshed && !await refresh()) return handler.next(err);

      final body = request.data;
      final retry = request.copyWith(
        data: body is FormData ? body.clone() : body,
        extra: {...request.extra, _retriedKey: true},
      );
      handler.resolve(await _dio.fetch(retry));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// 토큰을 재발급한다. 다시 로그인해야 하면 false를 돌려준다.
  static Future<bool> refresh() {
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  static Future<bool> _refresh() async {
    final session = AuthSession();
    final refreshToken = session.refreshToken;
    if (refreshToken == null) return false;
    // 재발급받는 사이에 로그아웃했으면, 다음에 로그인한 계정의 토큰을 덮어쓰거나 지우지 않는다.
    final isCurrent = session.watchLogin();
    try {
      final response = await createPictoDio().post(
        "/user-manager/refresh-token",
        data: {"refreshToken": refreshToken},
        options: withoutAuth,
      );
      if (!isCurrent()) return false;
      await session.save(
        accessToken: response.data["accessToken"],
        refreshToken: response.data["refreshToken"],
      );
      return true;
    } on DioException catch (e) {
      // 서버가 토큰을 거절한 때만 로그아웃한다. 네트워크 오류면 로그인 상태를 유지한다.
      if (e.response?.statusCode != 401) rethrow;
      if (!isCurrent()) return false;
      await session.clear();
      onSessionExpired?.call();
      return false;
    }
  }
}
