import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/marker/marker_widget.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';

enum PictoMarkerType {
  // 내 사진
  userPhoto,
  // 공유 폴더에 올린 다른 사람 사진
  folderPhoto,
  // 내 주변 사진
  aroundPhoto,
  // 지역 대표 사진
  representativePhoto,
}

class PictoMarker {
  PictoMarker({required this.photo, required this.type});

  final PictoMarkerType type;
  Photo photo;

  // 지도에 그린 그림과 그때 묶여 있던 사진의 수. 지도를 움직일 때마다 다시 그리지 않는다.
  BitmapDescriptor? _icon;
  int? _iconCount;

  // 구글 지도에 올릴 마커로 바꾼다. count는 이 마커 하나로 묶은 사진의 수
  Future<Marker> toGoogleMarker({required int count, required VoidCallback onTap}) async {
    return Marker(
      position: LatLng(photo.lat, photo.lng),
      markerId: MarkerId(photo.photoId.toString()),
      icon: await _getIcon(count),
      consumeTapEvents: true,
      onTap: onTap,
    );
  }

  Future<BitmapDescriptor> _getIcon(int count) async {
    final drawn = _icon;
    if (drawn != null && _iconCount == count) return drawn;

    final image = await _decode(await PhotoStoreApi().downloadPhoto(
      photoId: photo.photoId,
      size: PhotoSize.thumbnail,
    ));
    final icon = await drawMarker(PhotoMarkerWidget(image: image, type: type, count: count));
    // 사진을 받지 못했으면 다음에 다시 그린다.
    if (image != null) {
      _icon = icon;
      _iconCount = count;
      image.dispose();
    }
    return icon;
  }

  Future<ui.Image?> _decode(Uint8List? data) async {
    if (data == null) return null;
    try {
      return await decodeImageFromList(data);
    } catch (_) {
      return null; // 열 수 없는 사진
    }
  }

  // 사진 식별키로 구분
  @override
  bool operator ==(Object other) => other is PictoMarker && other.photo.photoId == photo.photoId;

  @override
  int get hashCode => photo.photoId.hashCode;
}
