import 'dart:typed_data';

import 'package:flutter/material.dart';

// 사진. 이미지를 받지 못했거나 열 수 없으면 PICTO 로고를 보여준다.
class PhotoImage extends StatelessWidget {
  const PhotoImage({super.key, required this.imageData, this.width, this.height});

  final Uint8List? imageData;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      color: Colors.white,
      width: width,
      height: height,
      child: Image.asset('assets/images/picto_logo.png', fit: BoxFit.cover),
    );
    if (imageData == null) return logo;
    return Image.memory(
      imageData!,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => logo,
    );
  }
}
