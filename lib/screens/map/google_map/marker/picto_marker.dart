import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/marker/marker_widget.dart';
import 'package:widget_to_marker/widget_to_marker.dart';

enum PictoMarkerType {
  // 내 사진
  userPhoto,
  // 공유 폴더에 올린 다른 사람 사진
  folderPhoto,
  // 내 주변 사진
  aroundPhoto,
  // 지역 대표 사진
  representativePhoto,
  // 내 위치
  userPos,
}

class PictoMarker {
  PictoMarker({required this.photo, required this.type, this.imageData});

  final PictoMarkerType type;
  Photo photo;

  // 내려받은 이미지. 아직 받지 않았거나 받지 못했으면 null
  Uint8List? imageData;

  // 구글 지도에 올릴 마커로 바꾼다.
  Future<Marker> toGoogleMarker({required VoidCallback onTap}) async {
    return Marker(
      position: LatLng(photo.lat, photo.lng),
      markerId: MarkerId(photo.photoId.toString()),
      icon: await MarkerWidget(imageData: imageData, type: type).toBitmapDescriptor(
        // 실제 마커에 띄워질 이미지는 imageSize 파라미터에 좌지우지 된다.
        logicalSize: const Size(300, 300),
        imageSize: const Size(500, 500),
      ),
      consumeTapEvents: true,
      onTap: onTap,
    );
  }

  // 사진 식별키로 구분
  @override
  bool operator ==(Object other) => other is PictoMarker && other.photo.photoId == photo.photoId;

  @override
  int get hashCode => photo.photoId.hashCode;
}
