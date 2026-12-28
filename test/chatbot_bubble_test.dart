import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/bot/chatbot_bubble.dart';
import 'package:picto_frontend/screens/bot/chatbot_photo.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/theme.dart';

// 1x1 크기의 사진
final _photo = base64Decode(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
);

ChatbotMsg _msg(ChatbotStatus status, String content, {List<PhotoData> images = const []}) =>
    ChatbotMsg(
      sendDatetime: 0,
      content: content,
      isMe: status == ChatbotStatus.isMe,
      images: images,
      status: status,
    );

Future<void> _pump(WidgetTester tester, ChatbotMsg msg, {ChatbotMsg? preMsg}) {
  return tester.pumpWidget(GetMaterialApp(
    theme: PictoThemeData.init(),
    // 큰 글씨를 쓰는 좁은 휴대폰에서도 넘치지 않아야 한다.
    home: MediaQuery(
      data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(1.5)),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: SingleChildScrollView(child: ChatbotBubble(msg: msg, preMsg: preMsg)),
          ),
        ),
      ),
    ),
  ));
}

// 줄이 낱말 안에서 끊기지 않도록 글자 사이에 넣은 문자는 빼고 찾는다.
Finder _text(String text) => find.byWidgetPredicate(
      (widget) => widget is Text && (widget.data ?? '').replaceAll('\u200D', '').contains(text),
      description: 'text containing "$text"',
    );

void main() {
  testWidgets('답을 기다리는 동안 기다린다는 표시를 보여준다', (tester) async {
    await _pump(tester, _msg(ChatbotStatus.sending, ""));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_text("답을 쓰고 있어요"), findsOneWidget);
  });

  testWidgets('내 질문은 보낸 사진과 함께 보여준다', (tester) async {
    final images = [PhotoData(data: _photo), PhotoData(data: _photo)];
    await _pump(tester, _msg(ChatbotStatus.isMe, "두 사진을 비교해줘", images: images));
    expect(_text("두 사진을 비교해줘"), findsOneWidget);
    expect(find.byType(ChatbotPhoto), findsNWidgets(2));
    expect(_text("픽토리"), findsNothing);
  });

  testWidgets('일반 답변은 꾸밈 기호를 빼고 글 그대로 보여준다', (tester) async {
    await _pump(tester, _msg(ChatbotStatus.intro, "## 야경\n**17:40**에 찍으세요. ${'가' * 200}"));
    expect(_text("야경\n17:40에 찍으세요."), findsOneWidget);
    expect(_text("*"), findsNothing);
  });

  testWidgets('빈 답변이면 다시 물어보도록 안내한다', (tester) async {
    await _pump(tester, _msg(ChatbotStatus.intro, ""));
    expect(_text("보여줄 답이 없어요"), findsOneWidget);
  });

  testWidgets('분석 답변은 제목을 빼고, 촬영 가이드는 버튼으로 연다', (tester) async {
    await _pump(
      tester,
      _msg(
        ChatbotStatus.analysis,
        "=== 사진 분석 ===\n\n구도\n안정적입니다.\n\n=== 촬영 가이드라인 ===\n\n조금 더 밝게 찍으세요.",
      ),
    );
    expect(_text("사진 분석"), findsNothing);
    expect(_text("안정적입니다."), findsOneWidget);
    expect(_text("조금 더 밝게 찍으세요."), findsNothing);

    await tester.tap(find.text("촬영 가이드 보기"));
    await tester.pumpAndSettle();
    expect(_text("조금 더 밝게 찍으세요."), findsOneWidget);
  });

  testWidgets('비교 답변은 앞의 질문에 있는 두 사진과 나란히 보여준다', (tester) async {
    final question = _msg(
      ChatbotStatus.isMe,
      "두 사진을 비교해줘",
      images: [PhotoData(data: _photo), PhotoData(data: _photo)],
    );
    const content = "### 이미지 1\n노을이 곱습니다.\n\n### 이미지 2\n산이 높습니다.\n\n### 결론\n둘 다 좋습니다.\n\n덧붙이는 말";
    await _pump(tester, _msg(ChatbotStatus.compare, content), preMsg: question);
    expect(find.byType(ChatbotPhoto), findsNWidgets(2));
    for (final text in [
      "첫 번째 사진",
      "노을이 곱습니다.",
      "두 번째 사진",
      "산이 높습니다.",
      "비교 결과",
      "둘 다 좋습니다.",
      "덧붙이는 말"
    ]) {
      expect(_text(text), findsOneWidget, reason: text);
    }
    expect(_text("이미지 1"), findsNothing);
  });

  testWidgets('추천 답변은 찾은 사진을 설명과 함께 보여준다', (tester) async {
    final images = [
      PhotoData(photoId: 1, data: _photo, content: "아주 긴 설명 " * 20),
      PhotoData(photoId: 2, data: _photo),
      // 사진이 아닌 자료
      PhotoData(photoId: 3, data: Uint8List.fromList([1, 2, 3])),
    ];
    await _pump(tester, _msg(ChatbotStatus.recommend, "", images: images));
    expect(_text("사진 3장을 찾았어요"), findsOneWidget);
    expect(find.byType(ChatbotPhoto), findsNWidgets(3));
    expect(_text("아주 긴 설명"), findsOneWidget);

    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('형식이 어긋난 답변은 받은 글을 그대로 보여준다', (tester) async {
    for (final status in [
      ChatbotStatus.analysis,
      ChatbotStatus.compare,
      ChatbotStatus.recommend,
    ]) {
      await _pump(tester, _msg(status, "사진이 없어 답할 수 없습니다."));
      expect(_text("사진이 없어 답할 수 없습니다."), findsOneWidget, reason: "$status");
    }
    // 분석 없이 가이드만 온 답변
    await _pump(tester, _msg(ChatbotStatus.analysis, "=== 촬영 가이드라인 ===\n밝게 찍으세요."));
    expect(find.text("촬영 가이드 보기"), findsOneWidget);
    // 제목과 본문이 나뉘지 않은 비교
    await _pump(tester, _msg(ChatbotStatus.compare, "하나\n\n둘\n\n셋"));
    expect(_text("하나"), findsOneWidget);
  });

  test('답변의 종류는 첫 줄을 먼저 보고 정한다', () {
    ChatbotStatus of(String response) => ChatbotViewModel.statusOf(response);
    expect(of("분석\n구도가 좋습니다."), ChatbotStatus.analysis);
    expect(of("비교\n두 사진을 분석했습니다."), ChatbotStatus.compare);
    expect(of("검색\n"), ChatbotStatus.recommend);
    expect(of("기타\n두 사진을 비교하려면 사진을 보내주세요."), ChatbotStatus.intro);
    expect(of("사진 비교 결과입니다."), ChatbotStatus.compare);
    expect(of(""), ChatbotStatus.intro);
  });
}
