import 'package:flutter/material.dart';

/// [context]가 있는 화면이나 창만 닫는다. 이미 닫혔으면 아무 일도 하지 않는다.
///
/// 서버의 응답을 기다리는 동안 알림을 눌러 다른 화면을 열었거나 오류 창이 떴을 수 있다.
/// 그때 Get.back()을 부르면 맨 위에 있는 것이 닫히므로, 대신 이 화면만 그 아래에서 뺀다.
void closeScreen(BuildContext context) {
  final route = context.mounted ? ModalRoute.of(context) : null;
  if (route == null || !route.isActive) return;
  final navigator = Navigator.of(context);
  route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
}
