import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/marker/marker_widget.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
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

    final image = await PhotoStoreApi().downloadPhoto(
      photoId: photo.photoId,
      size: PhotoSize.thumbnail,
    );
    final icon = await MarkerWidget(imageData: image, type: type, count: count).toBitmapDescriptor(
      // 실제 마커에 띄워질 이미지는 imageSize 파라미터에 좌지우지 된다.
      logicalSize: const Size(300, 300),
      imageSize: const Size(500, 500),
    );
    // 사진을 받지 못했으면 다음에 다시 그린다.
    if (image != null) {
      _icon = icon;
      _iconCount = count;
    }
    return icon;
  }

  // 사진 식별키로 구분
  @override
  bool operator ==(Object other) => other is PictoMarker && other.photo.photoId == photo.photoId;

  @override
  int get hashCode => photo.photoId.hashCode;
}
