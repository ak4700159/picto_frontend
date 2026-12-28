import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 대화에 담긴 사진. 크기는 부모가 정하며, 열 수 없는 사진이면 [placeholder]를 보여준다.
class ChatbotPhoto extends StatelessWidget {
  const ChatbotPhoto({
    super.key,
    required this.data,
    this.placeholder = const Icon(Icons.image_not_supported_outlined, color: PictoColors.faint),
  });

  final Uint8List? data;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(child: this.placeholder);
    return ClipRRect(
      borderRadius: PictoRadius.medium,
      child: ColoredBox(
        color: PictoColors.surface,
        child: switch (data) {
          final data? => Image.memory(
              data,
              fit: BoxFit.cover,
              cacheWidth: 600,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => placeholder,
            ),
          null => placeholder,
        },
      ),
    );
  }
}
