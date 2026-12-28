import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/selection_bar.dart';
import 'package:picto_frontend/screens/map/selection_bar_view_model.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_screen.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/screens/photo/photo_screen.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/like_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Reply = FutureOr<(int status, Object? data)> Function(dynamic body);

// 응답이 늦거나 실패할 때 지도, 태그, 사진 화면이 서버와 어긋나지 않는지 확인한다.
void main() {
  late HttpServer server;

  // "메서드 주소" -> 서버의 답. 정하지 않은 요청에는 빈 목록을 준다.
  final replies = <String, Reply>{};

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // 위젯 시험에서도 가짜 서버에 연결한다.
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final reply = replies["${request.method} ${request.uri.path}"];
      final (status, data) =
          await reply?.call(body.isEmpty ? null : jsonDecode(body)) ?? (200, const []);
      final response = request.response
        ..headers.contentType = ContentType.json
        ..persistentConnection = false
        ..statusCode = status
        ..write(jsonEncode(data));
      await response.close();
    });
    dotenv.testLoad(fileInput: "SERVER_URL=http://localhost:${server.port}");
  });

  tearDownAll(() => server.close(force: true));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession().save(accessToken: "token", refreshToken: "refresh", ownerId: 7);
    replies.clear();
    Get
      ..put(FolderViewModel())
      ..put(GoogleMapViewModel())
      ..put(SelectionBarViewModel())
      ..put(TagSelectionViewModel())
      ..put(CalendarViewModel())
      ..put(ProfileViewModel());
  });

  tearDown(Get.reset);

  Future<void> open(WidgetTester tester, {Widget home = const Text("홈")}) async {
    tester.view
      ..physicalSize = const Size(412, 880)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: PictoThemeData.init(),
      scaffoldMessengerKey: messengerKey,
      initialRoute: '/home',
      getPages: [
        GetPage(name: '/home', page: () => Scaffold(body: Center(child: home))),
        GetPage(name: '/login', page: () => const Scaffold(body: Text("로그인 화면"))),
        GetPage(name: '/album', page: () => const Scaffold(body: Text("앨범"))),
        GetPage(name: '/notice', page: () => const Scaffold(body: Text("알림으로 연 화면"))),
        GetPage(name: '/tag', page: () => const TagSelectionScreen()),
        GetPage(name: '/photo', page: () => const PhotoScreen()),
      ],
    ));
  }

  // 돌아가는 표시가 있으면 pumpAndSettle이 끝나지 않으므로 창이 열리고 닫힐 만큼만 기다린다.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  // 위젯 시험의 시계는 멈춰 있으므로, 서버의 응답은 실제 시계로 기다린다.
  Future<void> pumpReal(WidgetTester tester, Duration duration) async {
    await tester.runAsync(() => Future.delayed(duration));
    await tester.pump(duration);
  }

  Future<void> pumpUntil(WidgetTester tester, bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await pumpReal(tester, const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
    // 화면이 함께 보낸 다른 요청도 끝나게 한다.
    for (var i = 0; i < 10; i++) {
      await pumpReal(tester, const Duration(milliseconds: 20));
    }
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('태그를 저장하는 동안에는 나가거나 다시 고를 수 없다', (tester) async {
    final saved = Completer<void>();
    replies["PUT /user-manager/tag"] = (_) async {
      await saved.future;
      return (200, null);
    };
    final viewModel = Get.find<TagSelectionViewModel>()..initTags(["산", "바다"]);
    await open(tester);
    Get.toNamed('/tag');
    await settle(tester);
    await tap(tester, find.text("고양이"));
    await tap(tester, find.text("저장"));

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text("저장하지 않고 나갈까요?"), findsNothing);
    await tester.tap(find.text("숲"), warnIfMissed: false);
    expect(viewModel.selectedTags, {"산", "바다", "고양이"});

    // 저장이 끝나면 태그 화면만 닫고, 그 위에 뜬 오류 창은 남긴다.
    showErrorPopup("위치를 저장하지 못했습니다.");
    await settle(tester);
    saved.complete();
    await pumpUntil(tester, () => !viewModel.isSaving.value);
    expect(find.text("위치를 저장하지 못했습니다."), findsOneWidget);
    await tap(tester, find.text("확인"));
    expect(Get.currentRoute, '/home');
    expect(find.text("홈"), findsOneWidget);
    expect(viewModel.savedTags, {"산", "바다", "고양이"});
    expect(viewModel.isChanged, isFalse);
  });

  testWidgets('기간을 저장하지 못하면 되돌리고, 그동안 정렬을 바꿀 수 없다', (tester) async {
    final failed = Completer<void>();
    final requests = [];
    replies["PATCH /user-manager/filter"] = (body) async {
      requests.add(body);
      await failed.future;
      return (500, null);
    };
    final viewModel = Get.find<SelectionBarViewModel>();
    await open(tester, home: const SelectionBar());
    await tap(tester, find.text("전체"));
    await tap(tester, find.text("한 달"));
    expect(find.text("한 달"), findsOneWidget);

    await tester.tap(find.text("좋아요순"), warnIfMissed: false);
    await settle(tester);
    expect(find.text("조회수순"), findsNothing);

    failed.complete();
    await pumpUntil(tester, () => find.text("고른 조건을 저장하지 못했습니다.").evaluate().isNotEmpty);
    expect((viewModel.sort.value, viewModel.period.value), ("좋아요순", "전체"));
    await tap(tester, find.text("확인"));
    await tap(tester, find.text("좋아요순"));
    expect(find.text("조회수순"), findsOneWidget);
    // 화면에는 띄어 쓰지만 서버는 "한달"만 받는다.
    expect(requests, [
      {"userId": 7, "sort": "좋아요순", "period": "한달"},
    ]);
  });

  testWidgets('좋아요를 눌렀는지 알지 못하면 다시 확인한 뒤에 바꾼다', (tester) async {
    var isLiked = true, isFailing = true, clicks = 0;
    replies["GET /photo-manager/photos/like"] = (_) => isFailing ? (500, null) : (200, isLiked);
    replies["POST /photo-manager/photos/like"] = (_) {
      isLiked = !isLiked;
      clicks++;
      return (200, null);
    };
    await open(tester, home: const LikeButton(photoId: 3, likes: 5));
    final button = find.byType(LikeButton);

    // 계속 확인하지 못하면 바꾸지 않는다.
    await tester.tap(button);
    await pumpUntil(tester, () => find.text("좋아요를 반영하지 못했습니다.").evaluate().isNotEmpty);
    await tap(tester, find.text("확인"));
    expect(find.text("5"), findsOneWidget);
    expect(clicks, 0);

    // 이미 누른 사진이면 취소된다.
    isFailing = false;
    await tester.tap(button);
    await pumpUntil(tester, () => clicks == 1);
    expect(isLiked, isFalse);
    expect(find.byIcon(Icons.favorite_outline), findsOneWidget);
    expect(find.text("4"), findsOneWidget);
  });

  group('사진을 삭제하는 동안', () {
    late Completer<void> deleted;

    // 앨범에서 사진을 열어 삭제하고 응답을 기다린다.
    Future<void> startDeleting(WidgetTester tester) async {
      deleted = Completer();
      replies["GET /photo-manager/photos/like"] = (_) => (200, false);
      replies["DELETE /photo-store/photos/9"] = (_) async {
        await deleted.future;
        return (200, null);
      };
      await open(tester);
      Get.toNamed('/album');
      await settle(tester);
      Get.toNamed('/photo', arguments: {
        "photo": Photo(photoId: 9, userId: 7, lat: 37.5, lng: 127, location: "서울", tag: "숲"),
      });
      await settle(tester);
      await tap(tester, find.byTooltip("메뉴"));
      await tap(tester, find.text("사진 삭제"));
      await tap(tester, find.text("삭제"));
    }

    bool isDeleted() => Get.find<GoogleMapViewModel>().removedPhotoIds.contains(9);

    testWidgets('오류 창이 뜨면 사진 화면만 닫고 창은 남긴다', (tester) async {
      await startDeleting(tester);
      showErrorPopup("좋아요를 반영하지 못했습니다.");
      await settle(tester);
      deleted.complete();
      await pumpUntil(tester, isDeleted);
      expect(find.byType(PhotoScreen, skipOffstage: false), findsNothing);
      await tap(tester, find.text("확인"));
      expect(Get.currentRoute, '/album');
      expect(find.text("앨범"), findsOneWidget);
    });

    testWidgets('알림을 눌러 다른 화면을 열었으면 그 화면은 닫지 않는다', (tester) async {
      await startDeleting(tester);
      Get.toNamed('/notice');
      await settle(tester);
      deleted.complete();
      await pumpUntil(tester, isDeleted);
      expect(find.text("알림으로 연 화면"), findsOneWidget);
      Get.back();
      await settle(tester);
      expect(find.text("앨범"), findsOneWidget);
    });

    testWidgets('사진 화면을 나갔으면 아래의 화면을 닫지 않는다', (tester) async {
      await startDeleting(tester);
      deleted.complete();
      Get.back(); // 화면이 닫히는 도중에 응답이 온다.
      await pumpUntil(tester, isDeleted);
      expect(Get.currentRoute, '/album');
    });
  });

  testWidgets('로그인이 만료되면 만료되었다는 안내만 보여준다', (tester) async {
    replies["PATCH /user-manager/password"] = (_) => (401, null);
    replies["POST /user-manager/refresh-token"] = (_) => (401, null);
    AuthInterceptor.onSessionExpired = () {
      Get.offAllNamed('/login');
      showErrorPopup(sessionExpiredMsg);
    };
    await open(tester);
    showPasswordChangePopup();
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, "12345678");
    await tester.enterText(find.byType(TextFormField).last, "12345678");
    await tester.tap(find.text("변경"));
    await pumpUntil(tester, () => find.text(sessionExpiredMsg).evaluate().isNotEmpty);
    expect(find.byType(Dialog), findsOneWidget);
    await tap(tester, find.text("확인"));
    expect(find.text("로그인 화면"), findsOneWidget);
  });
}
