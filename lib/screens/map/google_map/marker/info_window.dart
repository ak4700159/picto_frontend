import 'package:flutter/material.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/marker/marker_widget.dart';
import 'package:picto_frontend/screens/map/google_map/marker/photo_caption.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/theme.dart';

/// 사진 마커를 누르면 뜨는 작은 창. 누르면 사진을 자세히 볼 수 있다.
class PhotoInfoWindow extends StatelessWidget {
  const PhotoInfoWindow({super.key, required this.photo});

  final Photo photo;

  @override
  Widget build(BuildContext context) {
    return _InfoWindow(
      markerHeight: PhotoMarkerWidget.height,
      onTap: () => openPhoto(photo),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Flexible(child: PhotoCaption(photo: photo)),
          const Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: PictoColors.primary,
            semanticLabel: "자세히 보기",
          ),
        ],
      ),
    );
  }
}

/// 내 위치를 누르면 뜨는 작은 창
class PositionInfoWindow extends StatelessWidget {
  const PositionInfoWindow({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoWindow(
      markerHeight: UserMarkerWidget.size / 2,
      child: Text("현재 위치", style: Theme.of(context).textTheme.labelMedium),
    );
  }
}

class _InfoWindow extends StatelessWidget {
  const _InfoWindow({required this.markerHeight, this.onTap, required this.child});

  // 마커를 가리지 않도록 비워 둘 높이
  final double markerHeight;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: markerHeight + 2),
        child: Material(
          color: Colors.white,
          elevation: 4,
          borderRadius: PictoRadius.medium,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
