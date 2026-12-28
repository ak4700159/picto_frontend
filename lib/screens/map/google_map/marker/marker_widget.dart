import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/widgets/photo_image.dart';

// 지도에 그려질 마커의 모양
class MarkerWidget extends StatelessWidget {
  const MarkerWidget({super.key, this.imageData, required this.type, this.count = 1});

  final Uint8List? imageData;
  final PictoMarkerType type;

  // 마커 하나로 묶은 사진의 수
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      PictoMarkerType.userPhoto => Colors.white,
      PictoMarkerType.folderPhoto => Colors.grey,
      PictoMarkerType.representativePhoto => Colors.white,
      PictoMarkerType.aroundPhoto => Colors.blueAccent,
      PictoMarkerType.userPos => Colors.blue,
    };

    if (type == PictoMarkerType.userPos) {
      return Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(100),
            boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.57), blurRadius: 5)],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: PhotoImage(imageData: imageData),
        ),
      ),
    );
  }
}
