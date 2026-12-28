import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/chatbot_room.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/screens/login/sub_screen/register_view_model.dart';
import 'package:picto_frontend/screens/map/selection_bar_view_model.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = 7, friend = 8;

/// 로그인, 챗봇, 사진 편집 서버를 흉내 낸다. 이메일의 @ 앞이 사용자 번호다.
class FakeServer {
  FakeServer._(this._server) {
    _server.listen((request) async {
      final body =
          utf8.decode(await request.expand((bytes) => bytes).toList(), allowMalformed: true);
      final path = request.uri.path;
      await delays[path]?.future;
      final response = request.response
        ..statusCode = failing.contains(path) ? 500 : 200
        ..headers.contentType = ContentType.json
        ..persistentConnection = false;
      final Object answer = switch (path.split("/").where((part) => part.isNotEmpty).toList()) {
        ["user-manager", "signin"] => {
            "data": {
              "accessToken": "token",
              "refreshToken": "refresh",
              "userId": int.parse((jsonDecode(body)["email"] as String).split("@").first),
            },
          },
        ["user-manager", "user-all", _] => {
            "filter": {"sort": "좋아요순", "period": "전체"},
            "tags": [],
            "user": {"accountName": "picto", "profileActive": true},
          },
        ["folder-manager", "folders", "shares", "notices"] => [
            {
              "id": 3,
              "folderId": 1,
              "folderName": "가족 여행",
              "senderId": 9,
              "type": "INVITE",
              "createdDatetime": 0,
            },
          ],
        ["folder-manager", ...] => [],
        ["user-manager", "users", final id] => {"userId": int.parse(id), "accountName": "민수"},
        ["process"] => {"response": "기타\n답이에요"},
        ["upload", "upscale"] => {"success": true, "result": "result.jpg"},
        _ => {},
      };
      await (response..write(jsonEncode(answer))).close();
    });
  }

  static Future<FakeServer> start() async =>
      FakeServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  // 주소 -> 완료할 때까지 답을 미룬다.
  final delays = <String, Completer<void>>{};

  // 실패로 답할 주소
  final failing = <String>{};

  int get port => _server.port;

  Future<void> close() => _server.close(force: true);
}

void main() {
  late FakeServer server;
  late Directory directory;
  late LoginViewModel loginViewModel;
  late ChatbotViewModel chatbot;
  late ComfyuiViewModel comfyui;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // 가짜 서버에 연결한다.
    server = await FakeServer.start();
    final url = "http://localhost:${server.port}";
    dotenv.testLoad(fileInput: "SERVER_URL=$url\nCHATBOT_URL=$url\nCOMFYUI_URL=$url");
    Hive
      ..registerAdapter(ChatbotRoomAdapter())
      ..registerAdapter(PhotoDataAdapter())
      ..registerAdapter(ChatbotMsgAdapter())
      ..registerAdapter(ChatbotStatusAdapter())
      ..registerAdapter(ComfyuiResultPhotoAdapter())
      ..registerAdapter(ComfyuiPhotoTypeAdapter());
  });

  tearDownAll(() => server.close());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server.delays.clear();
    server.failing.clear();
    directory = await Directory.systemTemp.createTemp("picto");
    Hive.init(directory.path);
    Get.testMode = true; // 화면 없이 이동한다.
    AppConfig.enrollGetxController();
    loginViewModel = Get.find();
    chatbot = Get.find();
    comfyui = Get.find();
  });

  tearDown(() async {
    Get.reset();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> login(int userId) =>
      loginViewModel.login(email: "$userId@example.com", password: "password");

  Future<void> ask(String question) {
    chatbot.startChat();
    return chatbot.sendMsg(question);
  }

  Future<void> editPhoto() {
    final photo = XFile("test/assets/photo.jpg");
    comfyui.jobs[ComfyuiPhotoType.upscaling] =
        EditJob(photo: photo, original: File(photo.path).readAsBytesSync());
    return comfyui.start(ComfyuiPhotoType.upscaling);
  }

  List<String> questions() => [for (final room in chatbot.chatbotRooms) room.messages[1].content];

  Future<void> waitUntil(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
  }

  test('픽토리 대화와 편집 결과는 로그인한 계정의 것만 보인다', () async {
    await login(me);
    await ask("내 질문");
    await editPhoto();
    chatbot.textEditorController.text = "쓰던 글";

    await loginViewModel.logout();
    expect(chatbot.currentRoom.value, isNull);
    expect(chatbot.textEditorController.text, isEmpty);

    await login(friend);
    expect(questions(), isEmpty);
    expect(comfyui.previousPhotos, isEmpty);

    await loginViewModel.logout();
    await login(me);
    expect(questions(), ["내 질문"]);
    expect(chatbot.chatbotRooms.single.messages.last.content, "답이에요");
    expect(comfyui.previousPhotos, hasLength(1));
  });

  test('계정을 나누기 전에 저장한 대화는 처음 로그인한 계정으로 옮긴다', () async {
    final old = await Hive.openBox("chatbot");
    await old.put(
      "1",
      ChatbotRoom(createdDatetime: 1)
        ..messages.add(ChatbotMsg(
          sendDatetime: 2,
          content: "예전 질문",
          isMe: true,
          images: [],
          status: ChatbotStatus.isMe,
        )),
    );
    await old.close();

    // 로그인한 채로 업데이트한 앱을 켠다.
    await AuthSession().save(accessToken: "token", refreshToken: "refresh", ownerId: me);
    await loginViewModel.enterApp();
    expect(questions(), ["예전 질문"]);

    await loginViewModel.logout();
    await login(friend);
    expect(questions(), isEmpty);
  });

  test('탈퇴하면 그 계정의 대화와 편집 결과만 기기에서 지운다', () async {
    await login(friend);
    await ask("친구의 질문");
    await loginViewModel.logout();
    await login(me);
    await ask("내 질문");
    await editPhoto();

    List<String> saved() => [
          for (final file in directory.listSync())
            if (file.path.endsWith(".hive")) file.uri.pathSegments.last,
        ]..sort();
    expect(saved(), ["chatbot_7.hive", "chatbot_8.hive", "comfyui_7.hive", "comfyui_8.hive"]);
    loginViewModel.leaveApp(withdrawn: true);
    await waitUntil(() => saved().length == 2);
    expect(saved(), ["chatbot_8.hive", "comfyui_8.hive"]);

    await login(friend);
    expect(questions(), ["친구의 질문"]);
  });

  test('로그아웃한 뒤에 온 답은 다음 계정의 대화에 섞이지 않는다', () async {
    await login(me);
    final late = server.delays["/process"] = Completer();
    final myQuestion = ask("내 질문");
    await loginViewModel.logout();
    await login(friend);

    final next = server.delays["/process"] = Completer();
    final friendQuestion = ask("친구의 질문");
    late.complete();
    await myQuestion;
    expect(questions(), ["친구의 질문"]);
    // 다음 계정은 아직 답을 기다리고 있다.
    expect(chatbot.waitingRoom.value, chatbot.chatbotRooms.single);

    next.complete();
    await friendQuestion;
    expect(chatbot.waitingRoom.value, isNull);
    expect(chatbot.chatbotRooms.single.messages, hasLength(3));
  });

  testWidgets('로그아웃한 뒤에 온 저장과 초대의 결과는 다음 계정에 보이지 않는다', (tester) async {
    Get.testMode = false;
    await tester.pumpWidget(GetMaterialApp(
      scaffoldMessengerKey: messengerKey,
      initialRoute: '/login',
      getPages: [
        for (final name in ['/login', '/map']) GetPage(name: name, page: () => const Scaffold()),
      ],
    ));
    final filter = Get.find<SelectionBarViewModel>();
    final invitation = Get.find<FolderInvitationViewModel>();

    await tester.runAsync(() async {
      await login(me);
      await invitation.getInvitation();
      final notice = invitation.invitations.single.notice;
      Completer<void> delay(String path) => server.delays[path] = Completer();

      final replies = [
        delay("/user-manager/filter"),
        delay("/folder-manager/folders/shares/notices"),
        delay("/folder-manager/folders/shares/notices/3"),
      ];
      final waiting = [
        filter.changePeriod("하루"),
        invitation.getInvitation(),
        invitation.answerInvitation(notice, accept: true),
      ];
      await loginViewModel.logout();
      await login(friend);
      expect(filter.isSaving.value, isFalse);
      expect(filter.period.value, "전체");

      server.failing.add("/user-manager/filter");
      for (final reply in replies) {
        reply.complete();
      }
      await Future.wait(waiting);
    });
    await tester.pump();
    expect(filter.period.value, "전체");
    expect(invitation.invitations, isEmpty);
    expect(invitation.answering, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    loginViewModel.leaveApp();
    await tester.pump(const Duration(minutes: 1));
  });

  test('가입을 그만둔 뒤에 온 중복 확인 결과는 버린다', () async {
    final viewModel = Get.find<RegisterViewModel>()..changeEmail("new@example.com");
    final delay = server.delays["/user-manager/email/new%40example.com"] = Completer();
    final check = viewModel.checkEmail();
    viewModel.reset();
    delay.complete();
    await check;
    expect(viewModel.isEmailAvailable.value, isFalse);

    viewModel.changeEmail("new@example.com");
    await viewModel.checkEmail();
    expect(viewModel.isEmailAvailable.value, isTrue);
  });
}
