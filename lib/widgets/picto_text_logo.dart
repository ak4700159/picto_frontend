import 'package:picto_frontend/theme.dart';
import 'package:flutter/material.dart';

class PictoTextLogo extends StatelessWidget {
  const PictoTextLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'PICTO',
      style: TextStyle(
        fontFamily: "Roboto",
        fontSize: 28,
        color: PictoColors.primary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
