import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 토큰이 "new"일 때만 응답하는 가짜 서버로 로그인 토큰 재발급을 확인한다.
void main() {
  late HttpServer server;
  late Dio dio;
  late int refreshCount;
  late int refreshStatus;
  late int expiredCount;
  late List<String> bodies;

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final response = request.response..headers.contentType = ContentType.json;
      if (request.uri.path == "/user-manager/refresh-token") {
        refreshCount++;
        await Future.delayed(const Duration(milliseconds: 50));
        response.statusCode = refreshStatus;
        response.write(jsonEncode({"accessToken": "new", "refreshToken": "new-refresh"}));
      } else if (request.uri.path == "/refused") {
        response.statusCode = 400;
        response.write(jsonEncode({"error": "올릴 수 없는 사진입니다."}));
      } else if (request.headers.value("Authorization") != "Bearer new") {
        response.statusCode = 401;
      } else {
        bodies.add(body);
        response.write(jsonEncode({"ok": true}));
      }
      await response.close();
    });
    dotenv.testLoad(fileInput: "SERVER_URL=http://localhost:${server.port}/");
    dio = createPictoDio();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({"showMyPhotos": false});
    await AuthSession().save(accessToken: "old", refreshToken: "old-refresh", ownerId: 7);
    refreshCount = 0;
    refreshStatus = 200;
    expiredCount = 0;
    bodies = [];
    AuthInterceptor.onSessionExpired = () => expiredCount++;
  });

  tearDownAll(() => server.close(force: true));

  test('토큰이 만료되면 새로 받아 같은 요청을 다시 보낸다', () async {
    final response = await dio.post("/photos", data: {"id": 1});
    expect(response.data, {"ok": true});
    expect(jsonDecode(bodies.single), {"id": 1});
    expect(refreshCount, 1);

    // 새 토큰은 기기에도 저장한다.
    AuthSession().accessToken = null;
    await AuthSession().load();
    expect(AuthSession().accessToken, "new");
    expect(AuthSession().refreshToken, "new-refresh");
    expect(AuthSession().ownerId, 7);
  });

  test('파일을 올리다 토큰이 만료되어도 다시 올린다', () async {
    final data = FormData.fromMap({
      "file": MultipartFile.fromBytes([65, 66, 67], filename: "a.jpg")
    });
    await dio.post("/photos", data: data);
    expect(bodies.single, contains("ABC"));
  });

  test('여러 요청이 한꺼번에 거절되어도 재발급은 한 번만 한다', () async {
    await Future.wait([for (var i = 0; i < 5; i++) dio.get("/photos")]);
    expect(refreshCount, 1);
    expect(bodies.length, 5);
  });

  test('재발급도 거절되면 로그아웃하고 한 번만 알린다', () async {
    refreshStatus = 401;
    final requests = [for (var i = 0; i < 3; i++) dio.get("/photos")];
    for (final request in requests) {
      await expectLater(request, throwsA(isA<DioException>()));
    }
    expect(expiredCount, 1);
    expect(AuthSession().isLoggedIn, isFalse);
    // 화면 설정은 남긴다.
    expect((await SharedPreferences.getInstance()).getBool("showMyPhotos"), isFalse);
  });

  test('재발급받는 사이에 다른 계정으로 로그인했으면 그 계정의 토큰을 건드리지 않는다', () async {
    for (final status in [200, 401]) {
      refreshStatus = status;
      await AuthSession().save(accessToken: "old", refreshToken: "old-refresh", ownerId: 7);
      final refreshing = AuthInterceptor.refresh();
      await AuthSession().clear();
      await AuthSession().save(accessToken: "other", refreshToken: "other-refresh", ownerId: 8);
      expect(await refreshing, isFalse);
      expect(AuthSession().accessToken, "other");
      expect(AuthSession().refreshToken, "other-refresh");
    }
    expect(expiredCount, 0);
  });

  test('서버에 문제가 있어 재발급하지 못하면 로그인 상태를 유지한다', () async {
    refreshStatus = 503;
    await expectLater(dio.get("/photos"), throwsA(isA<DioException>()));
    expect(expiredCount, 0);
    expect(AuthSession().isLoggedIn, isTrue);
  });

  test('서버가 알려 준 오류 문구를 그대로 보여준다', () async {
    try {
      await dio.get("/refused");
      fail("오류가 나야 한다.");
    } on DioException catch (e) {
      expect(errorMessage(e, "실패"), "올릴 수 없는 사진입니다.");
    }
    expect(errorMessage(StateError("?"), "실패"), "실패");
  });
}
