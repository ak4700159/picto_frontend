import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 하단 메뉴와 말풍선 옆에 쓰는 작은 픽토리 아이콘
///
/// 그림 파일을 작게 줄이면 가는 선이 끊겨 보여서, 다른 아이콘과 같은 굵기로 직접 그린다.
class PictoryIcon extends StatelessWidget {
  const PictoryIcon({super.key, this.size = 26, this.color, this.selected = false});

  final double size;

  /// 정하지 않으면 [IconTheme]의 색
  final Color? color;

  /// 얼굴을 색으로 채운다. 하단 메뉴에서 고른 메뉴를 나타낸다.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PictoryPainter(color ?? IconTheme.of(context).color ?? PictoColors.ink, selected),
    );
  }
}

class _PictoryPainter extends CustomPainter {
  _PictoryPainter(this.color, this.selected);

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    // 아래 숫자는 모두 24칸짜리 눈금을 기준으로 한다.
    canvas.scale(size.width / 24);
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.9;
    final face = Paint()
      ..color = selected ? Colors.white : color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.7;

    // 헤드폰
    for (final x in [0.6, 19.4]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, 8.2, 4, 7.6), const Radius.circular(2)),
        fill,
      );
    }
    // 얼굴
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12, 12), width: 16, height: 19),
      selected ? fill : line,
    );
    if (selected) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(12, 12), width: 16, height: 19), line);
    }
    // 눈과 입
    canvas.drawLine(const Offset(10, 8.8), const Offset(10, 10.6), face);
    canvas.drawLine(const Offset(14, 8.8), const Offset(14, 10.6), face);
    canvas.drawPath(
      Path()
        ..moveTo(8.8, 14.6)
        ..quadraticBezierTo(12, 17.6, 15.2, 14.6),
      face,
    );
  }

  @override
  bool shouldRepaint(_PictoryPainter old) => old.color != color || old.selected != selected;
}
