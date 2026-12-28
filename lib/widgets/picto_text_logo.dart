import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 글자로 된 앱 로고
class PictoTextLogo extends StatelessWidget {
  const PictoTextLogo({super.key, this.fontSize = 28});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      'PICTO',
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: PictoColors.primary,
          ),
    );
  }
}
