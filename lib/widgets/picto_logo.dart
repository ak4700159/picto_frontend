import 'package:flutter/material.dart';

class PictoLogo extends StatelessWidget {
  const PictoLogo({super.key, required this.scale, required this.fontSize});

  final double scale;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
          ),
          child: Image.asset(
            'assets/images/picto_logo.png',
            fit: BoxFit.cover,
            scale: scale,
          ),
        ),
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.03,
        ),
        Text(
          "PICTO",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize),
        )
      ],
    );
  }
}
