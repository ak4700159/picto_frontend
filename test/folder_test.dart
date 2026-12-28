import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/calendar/calendar_screen.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_frame.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_create_screen.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_screen.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_send_screen.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_view_model.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/picker.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = 7;

Folder folder(int id, String name) =>
    Folder(folderId: id, name: name, generatorId: me, sharedDatetime: 0);

/// "메서드 주소"마다 [replies]에 정해 둔 응답을 준다. 정하지 않은 요청에는 빈 목록을 준다.
/// 늦게 오는 응답은 Completer로 만들고, 실패는 null로 나타낸다.
class FakeServer {
  final Map<String, FutureOr<Object?>> replies = {};
  final List<String> requests = [];
  final HttpServer _server;

  FakeServer._(this._server) {
    _server.listen((request) async {
      await request.drain<void>();
      final key = "${request.method} ${request.uri.path}";
      requests.add(key);
      final reply = replies.containsKey(key) ? await replies[key] : [];
      final response = request.response
        ..statusCode = reply == null ? 500 : 200
        ..headers.contentType = ContentType.json
        ..persistentConnection = false
        ..write(jsonEncode(reply));
      await response.close();
    });
  }

  static Future<FakeServer> start() async =>
      FakeServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  int get port => _server.port;

  Future<void> close() => _server.close(force: true);
}

void main() {
  late FakeServer server;
  late FolderViewModel folderViewModel;

  Future<void> login(int userId) =>
      AuthSession().save(accessToken: "token$userId", refreshToken: "refresh", ownerId: userId);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // 위젯 시험에서도 가짜 서버에 연결한다.
    await initializeDateFormatting();
    server = await FakeServer.start();
    dotenv.testLoad(fileInput: "SERVER_URL=http://localhost:${server.port}");
  });

  tearDownAll(() => server.close());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await login(me);
    server.replies.clear();
    server.requests.clear();
    folderViewModel = Get.put(FolderViewModel());
  });

  tearDown(Get.reset);

  // 위젯 시험의 시계는 멈춰 있으므로, 서버의 응답은 실제 시계로 기다린다.
  Future<void> pumpUntil(WidgetTester tester, bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('폴더를 지우는 동안 옮긴 화면은 닫지 않는다', (tester) async {
    folderViewModel.folders.addAll({
      for (final (id, name) in [(1, "가족 여행"), (2, "동아리"), (3, "산책")]) id: folder(id, name),
    });
    await tester.pumpWidget(GetMaterialApp(
      theme: PictoThemeData.init(),
      getPages: [
        GetPage(name: '/', page: () => const Scaffold(body: Text("폴더 목록"))),
        GetPage(name: '/folder', page: () => const FolderFrame()),
      ],
    ));

    Future<void> open(int folderId) async {
      final folder = folderViewModel.currentFolder.value = folderViewModel.folders[folderId];
      Get.toNamed('/folder', arguments: {"folder": folder});
      await tester.pumpAndSettle();
    }

    Future<Completer<Object?>> remove(int folderId) async {
      final reply = Completer<Object?>();
      server.replies["DELETE /folder-manager/folders/$folderId"] = reply.future;
      await tester.tap(find.byTooltip("폴더 메뉴"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("폴더 삭제"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("삭제"));
      await tester.pumpAndSettle();
      return reply;
    }

    await open(1);
    final reply = await remove(1);
    Get.back();
    await tester.pumpAndSettle();
    await open(2);
    reply.complete({});
    await pumpUntil(tester, () => !folderViewModel.folders.containsKey(1));
    expect(find.text("동아리"), findsOneWidget);

    // 지운 폴더 위에 연 화면은 함께 닫는다.
    final secondReply = await remove(2);
    Get.dialog(const Text("사진"));
    await tester.pumpAndSettle();
    secondReply.complete({});
    await pumpUntil(tester, () => !folderViewModel.folders.containsKey(2));
    expect(find.text("폴더 목록"), findsOneWidget);
    expect(find.text("사진"), findsNothing);

    // 나갔다가 같은 폴더를 다시 열었어도 닫는다.
    await open(3);
    final thirdReply = await remove(3);
    Get.back();
    await tester.pumpAndSettle();
    await open(3);
    thirdReply.complete({});
    await pumpUntil(tester, () => !folderViewModel.folders.containsKey(3));
    expect(find.text("폴더 목록"), findsOneWidget);
  });

  group('기다리는 동안 알림을 눌러 연 화면은 닫지 않는다:', () {
    // 버튼을 누르고 다른 화면을 연 뒤에 응답을 준다. 아래에 있던 화면만 닫혀야 한다.
    Future<void> check(
      WidgetTester tester, {
      required Widget Function() page,
      required Object arguments,
      Future<void> Function()? prepare,
      required String button,
      required String request,
      Object result = const {},
    }) async {
      tester.view
        ..physicalSize = const Size(412, 880)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Get.put(FolderInvitationViewModel());
      Get.put(FolderSelectionViewModel());
      folderViewModel.folders[1] = folder(1, "가족 여행");
      server.replies["GET /folder-manager/folders/shares/users/$me"] = [
        {"folderId": 1, "folderName": "가족 여행", "generatorId": me, "sharedDatetime": 0},
      ];
      final reply = Completer<Object?>();
      server.replies[request] = reply.future;
      await tester.pumpWidget(GetMaterialApp(
        theme: PictoThemeData.init(),
        scaffoldMessengerKey: messengerKey,
        getPages: [
          GetPage(name: '/', page: () => const Scaffold(body: Text("처음 화면"))),
          GetPage(name: '/page', page: page),
          GetPage(name: '/notice', page: () => const Scaffold(body: Text("알림으로 연 화면"))),
        ],
      ));
      Get.toNamed('/page', arguments: arguments);
      await tester.pumpAndSettle();
      await prepare?.call();
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await pumpUntil(tester, () => server.requests.contains(request));

      Get.toNamed('/notice');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      reply.complete(result);
      await pumpUntil(tester, () => find.byType(SnackBar).evaluate().isNotEmpty);
      expect(find.text("알림으로 연 화면"), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();
      expect(find.text("처음 화면"), findsOneWidget);
    }

    testWidgets('폴더 만들기', (tester) async {
      await check(
        tester,
        page: () => const FolderCreateScreen(),
        arguments: const {},
        prepare: () async {
          await tester.enterText(find.byType(TextFormField).first, "새 폴더");
          await tester.enterText(find.byType(TextFormField).last, "소개");
        },
        button: "만들기",
        request: "POST /folder-manager/folders",
        result: {"folderId": 2, "folderName": "새 폴더", "generatorId": me, "sharedDatetime": 0},
      );
    });

    testWidgets('초대 보내기', (tester) async {
      await check(
        tester,
        page: () => const FolderInvitationSendScreen(),
        arguments: const {"folderId": 1},
        prepare: () async => Get.find<FolderInvitationViewModel>()
            .selectedUsers
            .add(User.fromJson(const {"userId": 20, "accountName": "민수"})),
        button: "1명 초대하기",
        request: "POST /folder-manager/folders/shares",
      );
    });

    testWidgets('폴더에 담기', (tester) async {
      await check(
        tester,
        page: () => FolderSelectionScreen(),
        arguments: const {"photoId": 3},
        prepare: () => tester.tap(find.byType(Checkbox)),
        button: "1개 폴더에 담기",
        request: "POST /folder-manager/folders/1/photos/upload",
      );
    });
  });

  test('폴더에서 나간 뒤에 받은 사진도 목록에 알린다', () async {
    final photos = Completer<Object?>();
    server.replies["GET /folder-manager/folders/1/photos"] = photos.future;
    final trip = folderViewModel.folders[1] = folder(1, "가족 여행");
    final changing = folderViewModel.changeFolder(trip);
    folderViewModel.leaveFolder();
    final counts = <int>[];
    folderViewModel.folders.listen((folders) => counts.add(folders[1]!.photos.length));
    photos.complete([
      for (final id in [1, 2, 3]) {"photoId": id, "userId": me, "lat": 37.5, "lng": 127.0},
    ]);
    await changing;
    expect(counts, [3]);
  });

  test('초대 화면을 다시 열면 앞에서 찾던 사용자는 버린다', () async {
    final viewModel = FolderInvitationViewModel();
    for (final reply in [
      {"userId": 20, "accountName": "민수"},
      null, // 찾지 못했을 때의 오류도 보여주지 않는다.
    ]) {
      final found = Completer<Object?>();
      server.replies["GET /user-manager/users"] = found.future;
      viewModel.startInviting();
      final adding = viewModel.addUser(email: "minsu@example.com", folderId: 1);
      viewModel.startInviting();
      found.complete(reply);
      await adding;
      expect(viewModel.selectedUsers, isEmpty);
      expect(viewModel.emailError.value, isNull);
    }

    server.replies["GET /user-manager/users"] = {"userId": 20, "accountName": "민수"};
    expect(await viewModel.addUser(email: "minsu@example.com", folderId: 2), isTrue);
    expect(viewModel.selectedUsers.single.userId, 20);
  });

  testWidgets('캘린더에 사진을 받지 못하면 없다고 하지 않고 다시 시도하게 한다', (tester) async {
    folderViewModel.folders[1] = folder(1, "가족 여행");
    Get.put(CalendarViewModel());
    server.replies["GET /folder-manager/folders/1/photos"] = null;
    await tester.pumpWidget(GetMaterialApp(
      theme: PictoThemeData.init(),
      home: const CalendarScreen(),
    ));
    await pumpUntil(tester, () => find.text("사진을 불러오지 못했어요").evaluate().isNotEmpty);
    expect(find.text("이날 올린 사진이 없어요"), findsNothing);

    server.replies.clear();
    await tester.ensureVisible(find.text("다시 시도"));
    await tester.pump();
    await tester.tap(find.text("다시 시도"));
    await pumpUntil(tester, () => find.text("이날 올린 사진이 없어요").evaluate().isNotEmpty);
  });

  test('로그아웃한 뒤에 온 이전 로그인의 응답은 버린다', () async {
    final folders = Completer<Object?>();
    final uploaded = Completer<Object?>();
    final frame = {"photoId": 91, "lat": 37.5, "lng": 127.0};
    server.replies.addAll({
      "GET /folder-manager/folders/shares/users/$me": folders.future,
      "POST /validate": uploaded.future,
    });
    final viewModel = UploadViewModel()
      ..selectedImage.value = XFile("test/assets/photo.jpg")
      ..selectedFrame.value = Photo.fromJson(frame);
    final resetting = folderViewModel.resetFolder();
    final saving = viewModel.savePhoto();

    // 같은 계정으로 다시 로그인해서 사진을 고르고 올리는 중이다.
    folderViewModel.clear();
    viewModel.clear();
    expect(viewModel.isLoading.value, isFalse);
    await AuthSession().clear();
    await login(me);
    final image = viewModel.selectedImage.value = XFile("other.jpg");
    viewModel.isLoading.value = true;

    folders.complete([
      {"folderId": 1, "folderName": "가족 여행", "generatorId": me, "sharedDatetime": 0},
    ]);
    uploaded.complete({"photoId": 92, "lat": 37.5, "lng": 127.0});
    await Future.wait([resetting, saving]);
    expect(folderViewModel.folders, isEmpty);
    expect(viewModel.selectedImage.value, image);
    expect(viewModel.isLoading.value, isTrue);
    expect(server.requests.where((request) => request.startsWith("DELETE")), isEmpty);
  });

  test('갤러리를 여는 중에는 또 열지 않는다', () async {
    final picked = Completer<String?>();
    var count = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/image_picker'),
      (call) {
        count++;
        return picked.future;
      },
    );
    final first = pickPhotos(1);
    expect(await pickPhotos(1), isEmpty);
    expect(count, 1);
    picked.complete("photo.jpg");
    expect((await first).single.path, "photo.jpg");
    expect(await pickPhotos(1), hasLength(1));
  });
}
