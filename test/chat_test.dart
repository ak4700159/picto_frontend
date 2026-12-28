import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_chat_bubble.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_chat_screen.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = 7, friend = 8;

ChatMsg message(int id, {int userId = friend, String? content, DateTime? sentAt}) => ChatMsg(
      chattingId: id,
      userId: userId,
      accountName: "user$userId",
      content: content ?? "$id번째",
      sendDatetime: (sentAt ?? DateTime(2026, 12, 28, 18, 50)).millisecondsSinceEpoch,
    );

List<ChatMsg> range(int first, int last) => [for (var id = first; id <= last; id++) message(id)];

/// 채팅 서버처럼 메시지를 50개씩 나누어 주고, SockJS 방식의 STOMP로 새 메시지를 보낸다.
class FakeChatServer {
  final Map<int, List<ChatMsg>> messages = {};
  bool isFailing = false;

  final HttpServer _server;
  final List<WebSocket> _sockets = [];

  // 구독한 주소 -> 메시지를 보낼 함수
  final Map<String, void Function(Object data)> _subscribers = {};

  FakeChatServer._(this._server) {
    _server.listen((request) async {
      if (request.uri.path.endsWith("/websocket")) {
        return _accept(await WebSocketTransformer.upgrade(request));
      }
      final response = request.response
        ..headers.contentType = ContentType.json
        ..persistentConnection = false;
      if (isFailing) {
        response.statusCode = 503;
      } else if (request.uri.path.startsWith("/chat/folder/")) {
        response.write(jsonEncode(_getPage(request.uri).map(_toJson).toList()));
      } else {
        response.write("[]"); // 폴더의 참여자와 사진
      }
      await response.close();
    });
  }

  static Future<FakeChatServer> start() async =>
      FakeChatServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  int get port => _server.port;

  void reset() {
    messages.clear();
    isFailing = false;
    _subscribers.clear();
    for (final socket in _sockets) {
      socket.close();
    }
    _sockets.clear();
  }

  Future<void> close() => _server.close(force: true);

  List<ChatMsg> _getPage(Uri uri) {
    final before = int.tryParse(uri.queryParameters["before"] ?? "");
    final found = (messages[int.parse(uri.pathSegments.last)] ?? [])
        .where((message) => before == null || message.chattingId < before)
        .toList();
    final size = int.parse(uri.queryParameters["size"]!);
    return found.sublist(found.length > size ? found.length - size : 0);
  }

  Map<String, dynamic> _toJson(ChatMsg message) => {
        "chattingId": message.chattingId,
        "userId": message.userId,
        "accountName": message.accountName,
        "content": message.content,
        "sendDatetime": message.sendDatetime,
      };

  void _accept(WebSocket socket) {
    _sockets.add(socket);
    void send(String frame) {
      if (socket.readyState == WebSocket.open) socket.add("a${jsonEncode(["$frame\u0000"])}");
    }

    socket.add("o");
    socket.listen((data) {
      for (final String frame in jsonDecode(data)) {
        final lines = frame.split("\n");
        String header(String name) =>
            lines.firstWhere((line) => line.startsWith("$name:")).substring(name.length + 1);
        if (lines.first == "CONNECT") {
          send("CONNECTED\nversion:1.1\n\n");
        } else if (lines.first == "SUBSCRIBE") {
          final id = header("id");
          _subscribers[header("destination")] = (data) => send(
                "MESSAGE\nsubscription:$id\nmessage-id:1\ncontent-type:application/json\n\n"
                "${jsonEncode(data)}",
              );
        }
      }
    });
  }

  bool isWatching(int folderId) => _subscribers.containsKey("/subscribe/chat.$folderId");

  /// 메시지를 저장하고, 채팅을 보고 있는 사람에게 보낸다.
  void push(int folderId, ChatMsg message) {
    messages.putIfAbsent(folderId, () => []).add(message);
    _subscribers["/subscribe/chat.$folderId"]!(_toJson(message));
  }

  void delete(int folderId, int chattingId) {
    messages[folderId]!.removeWhere((message) => message.chattingId == chattingId);
    _subscribers["/subscribe/chat.$folderId"]!({"deletedChattingId": chattingId});
  }
}

void main() {
  late FakeChatServer server;
  late FolderViewModel viewModel;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // 위젯 시험에서도 가짜 서버에 연결한다.
    await initializeDateFormatting();
    server = await FakeChatServer.start();
    dotenv.testLoad(fileInput: "SERVER_URL=http://localhost:${server.port}");
  });

  tearDownAll(() => server.close());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession().save(accessToken: "token", refreshToken: "refresh", ownerId: me);
    server.reset();
    viewModel = Get.put(FolderViewModel());
  });

  tearDown(Get.reset);

  List<int> ids() => viewModel.currentMsgList.map((message) => message.chattingId).toList();
  List<int> numbers(int first, int last) => [for (var id = first; id <= last; id++) id];

  Future<void> waitUntil(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await Future.delayed(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
  }

  Future<void> open(int folderId) async {
    await viewModel.changeFolder(
      Folder(folderId: folderId, name: "여행", generatorId: me, sharedDatetime: 0),
    );
    await waitUntil(() => !viewModel.isChatLoading.value && server.isWatching(folderId));
  }

  group('최근 메시지 합치기', () {
    List<int> merge(
      List<ChatMsg> current,
      List<ChatMsg> latest, {
      required int lastId,
      required bool hasMore,
      bool hasGap = false,
    }) {
      final result = mergeLatestMessages(current, latest, lastId: lastId, hasMore: hasMore);
      expect(result.hasGap, hasGap);
      return result.messages.map((message) => message.chattingId).toList();
    }

    test('이전에 받아 둔 메시지에 이어 붙인다', () {
      expect(merge(range(1, 60), range(21, 70), lastId: 60, hasMore: true), numbers(1, 70));
    });

    test('기다리는 사이에 따로 도착한 메시지도 순서대로 넣는다', () {
      expect(merge([], range(1, 3), lastId: 0, hasMore: false), [1, 2, 3]);
      final current = [...range(1, 60), message(72), message(71)];
      expect(merge(current, range(21, 70), lastId: 60, hasMore: true), numbers(1, 72));
    });

    test('사이가 비면 이전 메시지를 뺀다', () {
      final current = [...range(1, 60), message(151)];
      expect(
        merge(current, range(101, 150), lastId: 60, hasMore: true, hasGap: true),
        numbers(101, 151),
      );
    });

    test('끊긴 동안 지워진 메시지를 뺀다', () {
      final latest = range(21, 71)..removeWhere((message) => message.chattingId == 30);
      expect(
        merge(range(1, 60), latest, lastId: 60, hasMore: true),
        [...numbers(1, 29), ...numbers(31, 71)],
      );
      expect(merge(range(1, 60), range(41, 60), lastId: 60, hasMore: false), numbers(41, 60));
      expect(merge(range(1, 3), [], lastId: 3, hasMore: false), isEmpty);
    });
  });

  group('대화 받기', () {
    test('첫 메시지까지 나누어 받는다', () async {
      server.messages[1] = range(1, 120);
      await open(1);
      expect(ids(), numbers(71, 120));
      await viewModel.loadOlderMessages();
      expect(ids(), numbers(21, 120));
      expect(viewModel.olderMessages.value, OlderMessages.available);
      await viewModel.loadOlderMessages();
      expect(ids(), numbers(1, 120));
      expect(viewModel.olderMessages.value, OlderMessages.none);
    });

    test('다시 연결되면 끊긴 동안의 메시지를 받는다', () async {
      server.messages[1] = range(1, 120);
      await open(1);
      server.messages[1]!.addAll(range(121, 130));
      await viewModel.loadLatestMessages();
      expect(ids(), numbers(71, 130));

      // 한 번에 받을 수 없을 만큼 쌓였으면 최근 메시지부터 다시 쌓는다.
      server.messages[1]!.addAll(range(131, 200));
      await viewModel.loadLatestMessages();
      expect(ids(), numbers(151, 200));
      await viewModel.loadOlderMessages();
      expect(ids(), numbers(101, 200));
    });

    test('받지 못했으면 다시 시도할 때 빠진 메시지까지 받는다', () async {
      server.messages[1] = range(1, 60);
      server.isFailing = true;
      await open(1);
      expect(viewModel.isChatFailed.value, isTrue);
      server.isFailing = false;
      await viewModel.loadLatestMessages();
      expect(viewModel.isChatFailed.value, isFalse);
      expect(ids(), numbers(11, 60));

      // 끊긴 동안의 메시지는 받지 못하고 그 뒤에 온 메시지만 있을 때
      server.messages[1]!.addAll(range(61, 100));
      server.isFailing = true;
      await viewModel.loadLatestMessages();
      server.push(1, message(101));
      await waitUntil(() => ids().last == 101);
      server.messages[1]!.addAll(range(102, 145));
      server.isFailing = false;
      await viewModel.loadLatestMessages();
      expect(ids(), numbers(96, 145));

      server.isFailing = true;
      await viewModel.loadOlderMessages();
      expect(viewModel.olderMessages.value, OlderMessages.failed);
      server.isFailing = false;
      await viewModel.loadOlderMessages();
      expect(ids(), numbers(46, 145));
    });

    test('실시간 메시지는 순서대로 한 번만 넣고, 지운 메시지는 되살리지 않는다', () async {
      server.messages[1] = range(1, 3);
      await open(1);
      server
        ..push(1, message(6))
        ..push(1, message(5))
        ..push(1, message(5));
      await waitUntil(() => ids().contains(5));
      server.messages[1]!.sort((a, b) => a.chattingId.compareTo(b.chattingId));
      expect(ids(), [1, 2, 3, 5, 6]);

      server.delete(1, 2);
      await waitUntil(() => !ids().contains(2));
      // 지우기 전에 만든 응답이 늦게 도착한 것처럼
      server.messages[1]!.insert(1, message(2));
      await viewModel.loadLatestMessages();
      expect(ids(), [1, 3, 5, 6]);
    });

    test('다른 폴더로 옮긴 뒤에 온 이전 폴더의 메시지는 버린다', () async {
      server.messages.addAll({1: range(1, 3), 2: range(11, 12)});
      await open(1);
      await open(2);
      server
        ..push(1, message(4))
        ..push(2, message(13));
      await waitUntil(() => ids().contains(13));
      expect(ids(), [11, 12, 13]);
    });
  });

  group('채팅 화면', () {
    // 위젯 시험의 시계는 멈춰 있으므로, 서버의 응답은 실제 시계로 기다린다.
    Future<void> pumpUntil(WidgetTester tester, bool Function() condition) async {
      for (var i = 0; i < 200 && !condition(); i++) {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(condition(), isTrue);
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> show(WidgetTester tester, {Size size = const Size(412, 880)}) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => open(1));
      await tester.pumpWidget(GetMaterialApp(
        theme: PictoThemeData.init(),
        home: Scaffold(body: FolderChatScreen(folder: viewModel.currentFolder.value!)),
      ));
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async => viewModel.disconnectChat());
    }

    testWidgets('위로 올리면 이전 메시지를 받고, 읽던 위치는 그대로 둔다', (tester) async {
      server.messages[1] = range(1, 120);
      await show(tester);
      expect(find.text("120번째"), findsOneWidget);
      expect(ids().length, 50);

      final controller = viewModel.chatScrollController;
      controller.jumpTo(controller.position.maxScrollExtent - 100);
      final offset = controller.offset;
      await pumpUntil(tester, () => ids().length == 100);
      expect(controller.offset, offset);
      await close(tester);
    });

    testWidgets('화면이 길어 스크롤할 수 없어도 이전 메시지를 받는다', (tester) async {
      server.messages[1] = range(1, 120);
      await show(tester, size: const Size(412, 6000));
      await pumpUntil(tester, () => ids().length == 120);
      expect(find.text("1번째"), findsOneWidget);
      await close(tester);
    });

    testWidgets('이전 대화를 읽는 동안 온 메시지는 버튼으로 알린다', (tester) async {
      server.messages[1] = range(1, 40);
      await show(tester);
      viewModel.chatScrollController.jumpTo(400);
      await tester.pump();
      final position = tester.getTopLeft(find.text("20번째"));

      await tester.runAsync(() async {
        for (final id in [41, 42, 43]) {
          server.push(1, message(id));
        }
        server.delete(1, 42);
        await waitUntil(() => ids().contains(43) && !ids().contains(42));
      });
      await tester.pump();
      expect(viewModel.unreadCount.value, 2);
      expect(tester.getTopLeft(find.text("20번째")), position);

      // 끊겼다가 다시 연결되는 동안 온 메시지도 센다.
      server.messages[1]!.add(message(44));
      await tester.runAsync(viewModel.loadLatestMessages);
      await tester.pump();
      expect(tester.getTopLeft(find.text("20번째")), position);

      await tester.tap(find.text("새 메시지 3개"));
      await tester.pumpAndSettle();
      expect(find.text("44번째"), findsOneWidget);
      expect(find.textContaining("새 메시지"), findsNothing);
      await close(tester);
    });

    testWidgets('긴 글과 큰 글자도 화면 안에 보이고, 키보드 위에 입력칸이 있다', (tester) async {
      server.messages[1] = [
        message(1, content: "아주 긴 글 " * 40),
        message(2, userId: me, content: "https://example.com/${"a" * 200}"),
      ];
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester, size: const Size(320, 640));
      expect(tester.getRect(find.textContaining("https")).left, greaterThan(20));
      expect(tester.getRect(find.textContaining("https")).right, lessThan(300));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(340));
      await close(tester);
    });

    testWidgets('대화가 없으면 안내하고, 비어 있거나 너무 긴 글은 보낼 수 없다', (tester) async {
      await show(tester, size: const Size(360, 640));
      expect(find.text("아직 나눈 대화가 없어요"), findsOneWidget);
      bool canSend() =>
          tester
              .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.arrow_upward))
              .onPressed !=
          null;

      for (final (text, expected) in [("  \n", false), ("안녕", true), ("가" * 501, false)]) {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump();
        expect(canSend(), expected);
      }
      expect(find.textContaining("501/500"), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('이어서 보낸 메시지는 이름과 시각을 한 번씩만 보여준다', (tester) async {
    DateTime at(int day, int hour, int minute) => DateTime(2026, 12, day, hour, minute);
    final folder = Folder(folderId: 1, name: "가족 여행", generatorId: me, sharedDatetime: 0);
    final messages = [
      message(1, sentAt: at(27, 9, 5)),
      message(2, sentAt: at(27, 9, 5)),
      message(3, sentAt: at(27, 9, 6)),
      message(4, sentAt: at(28, 9, 6)),
      message(5, userId: me, sentAt: at(28, 21, 7)),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          for (final (i, message) in messages.indexed)
            ChatBubble(
              folder: folder,
              message: message,
              previous: i > 0 ? messages[i - 1] : null,
              next: i < messages.length - 1 ? messages[i + 1] : null,
            ),
        ]),
      ),
    ));
    expect(find.text("user$friend"), findsNWidgets(2)); // 날마다 한 번
    expect(find.text("user$me"), findsNothing);
    expect(find.text("오전 9:05"), findsOneWidget);
    expect(find.text("오전 9:06"), findsNWidgets(2));
    expect(find.text("오후 9:07"), findsOneWidget);
    expect(find.text("2026년 12월 27일 일요일"), findsOneWidget);
    expect(find.text("2026년 12월 28일 월요일"), findsOneWidget);
  });
}
