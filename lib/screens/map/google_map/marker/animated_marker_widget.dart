import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/widgets/photo_image.dart';

// 마커를 눌렀을 때 목록에 나오는 사진
class AnimatedMarkerWidget extends StatelessWidget {
  const AnimatedMarkerWidget({super.key, this.imageData, required this.type});

  final Uint8List? imageData;
  final PictoMarkerType type;

  @override
  Widget build(BuildContext context) {
    final borderColor = switch (type) {
      PictoMarkerType.representativePhoto => Colors.white,
      PictoMarkerType.aroundPhoto => Colors.blueAccent,
      _ => AppConfig.mainColor,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Transform.scale(scale: value, child: child),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          width: 130,
          height: 130,
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: PhotoImage(imageData: imageData),
          ),
        ),
      ),
    );
  }
}
