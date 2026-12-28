import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 편집할 사진이나 편집한 사진. 화질을 높인 사진은 아주 커서 원래 크기로 풀면 메모리가 부족해질 수
/// 있으므로, 긴 쪽이 [maxSize]를 넘지 않게 줄여서 푼다.
class EditedPhoto extends StatelessWidget {
  const EditedPhoto(this.data, {super.key, required this.maxSize, this.fit = BoxFit.contain});

  final Uint8List data;
  final double maxSize;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final pixels = (maxSize * MediaQuery.devicePixelRatioOf(context)).round();
    return Image(
      image: ResizeImage(
        MemoryImage(data),
        width: pixels,
        height: pixels,
        policy: ResizeImagePolicy.fit,
      ),
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const Center(
        child: Icon(Icons.image_not_supported_outlined, color: PictoColors.faint),
      ),
    );
  }
}
