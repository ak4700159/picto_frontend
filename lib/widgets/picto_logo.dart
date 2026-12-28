import 'package:flutter/material.dart';
import 'package:picto_frontend/widgets/picto_text_logo.dart';

/// 그림과 앱 이름으로 된 로고
class PictoLogo extends StatelessWidget {
  const PictoLogo({super.key, required this.scale, required this.fontSize});

  /// 그림의 크기. 값이 클수록 작아진다(2이면 절반).
  final double scale;

  /// 앱 이름의 크기. 0이면 그림만 보여준다.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/picto_logo.png', scale: scale),
        if (fontSize > 0) ...[
          const SizedBox(height: 12),
          PictoTextLogo(fontSize: fontSize),
        ],
      ],
    );
  }
}
