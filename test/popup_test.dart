import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';

void main() {
  Future<void> open(WidgetTester tester, {Size size = const Size(360, 640)}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: PictoThemeData.init(),
      scaffoldMessengerKey: messengerKey,
      home: const Scaffold(body: Text("화면")),
    ));
  }

  testWidgets('확인을 누르면 창을 닫고 한 번만 실행한다', (tester) async {
    await open(tester);
    var count = 0;
    showConfirmDialog(
      title: "삭제할까요?",
      confirmText: "삭제",
      destructive: true,
      onConfirm: () => count++,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("삭제"));
    await tester.pumpAndSettle();
    expect(find.text("삭제할까요?"), findsNothing);
    expect(count, 1);
  });

  testWidgets('취소를 누르면 실행하지 않는다', (tester) async {
    await open(tester);
    showConfirmDialog(
      title: "삭제할까요?",
      confirmText: "삭제",
      onConfirm: () => fail("취소했는데 실행했다"),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("취소"));
    await tester.pumpAndSettle();
    expect(find.text("삭제할까요?"), findsNothing);
  });

  testWidgets('긴 안내도 낮은 화면에서 넘치지 않는다', (tester) async {
    await open(tester, size: const Size(320, 400));
    showErrorPopup("사진을 올리지 못했습니다. " * 40);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Get.back();
    await tester.pumpAndSettle();
    showGuidePopup("구도\n${"화면을 셋으로 나눕니다. " * 40}\n\n빛\n해를 등지고 찍습니다.");
    await tester.pumpAndSettle();
    expect(find.text("촬영 가이드"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('새 알림은 앞의 알림을 밀어낸다', (tester) async {
    await open(tester);
    showMsgPopup("첫 번째");
    await tester.pump(const Duration(milliseconds: 500));
    showMsgPopup("두 번째");
    await tester.pumpAndSettle();
    expect(find.text("첫 번째"), findsNothing);
    expect(find.text("두 번째"), findsOneWidget);
  });
}
