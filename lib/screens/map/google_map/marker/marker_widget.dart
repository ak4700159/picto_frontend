import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show BitmapDescriptor;
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/theme.dart';
import 'package:widget_to_marker/widget_to_marker.dart';

/// 마커 위젯을 지도에 올릴 그림으로 바꾼다. 기기의 화소 밀도로 그리므로 위젯에 적은 크기 그대로 보인다.
Future<BitmapDescriptor> drawMarker(Widget marker) {
  final ratio = WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
  const size = Size.square(120);
  return marker.toBitmapDescriptor(
    logicalSize: size,
    imageSize: size * ratio,
    // 사진을 미리 풀어서 넘기므로 기다리지 않고 바로 그린다.
    waitToRender: Duration.zero,
  );
}

const _shadow = [BoxShadow(color: Color(0x401b1726), blurRadius: 4, offset: Offset(0, 1))];

/// 지도에 놓을 사진. 앱 화면 밖에서 그려지므로 테마를 쓸 수 없다.
class PhotoMarkerWidget extends StatelessWidget {
  const PhotoMarkerWidget({super.key, required this.image, required this.type, this.count = 1});

  // 사진을 받지 못했으면 null
  final ui.Image? image;
  final PictoMarkerType type;

  // 마커 하나로 묶은 사진의 수
  final int count;

  static const _frameSize = 64.0;
  static const _badgeSize = 22.0;

  // 그림자와 묶인 수가 사진 틀 밖으로 나오는 만큼
  static const _margin = 7.0;

  /// 지도의 위치부터 마커 위쪽 끝까지의 높이
  static const height = _margin + _frameSize + _badgeSize / 2 + 3;

  @override
  Widget build(BuildContext context) {
    final (color, iconColor, icon) = switch (type) {
      PictoMarkerType.userPhoto => (PictoColors.primary, Colors.white, Icons.person),
      PictoMarkerType.folderPhoto => (PictoColors.primaryTint, PictoColors.primary, Icons.folder),
      PictoMarkerType.aroundPhoto => (Colors.white, PictoColors.ink, Icons.near_me),
      PictoMarkerType.representativePhoto => (PictoColors.ink, Colors.white, Icons.star),
    };
    return SizedBox(
      width: _frameSize + _margin * 2,
      height: height,
      child: Stack(
        children: [
          Positioned(
            left: _margin,
            top: _margin,
            child: Container(
              width: _frameSize,
              height: _frameSize,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(17)),
                boxShadow: _shadow,
              ),
              child: ClipRRect(
                borderRadius: PictoRadius.medium,
                child: image == null
                    ? const ColoredBox(
                        color: PictoColors.surface,
                        child: Icon(Icons.image_outlined, color: PictoColors.faint),
                      )
                    : RawImage(image: image, fit: BoxFit.cover),
              ),
            ),
          ),
          // 사진의 종류. 아래 끝이 사진을 찍은 곳을 가리킨다.
          Positioned(
            left: 0,
            right: 0,
            bottom: 3,
            child: Center(
              child: Container(
                width: _badgeSize,
                height: _badgeSize,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: _shadow,
                ),
                child: Icon(icon, size: 13, color: iconColor),
              ),
            ),
          ),
          if (count > 1)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                constraints: const BoxConstraints(minWidth: _badgeSize),
                height: _badgeSize,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: PictoColors.ink,
                  borderRadius: BorderRadius.circular(_badgeSize / 2),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  count > 99 ? "99+" : "$count",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 내 위치
class UserMarkerWidget extends StatelessWidget {
  const UserMarkerWidget({super.key});

  static const size = 32.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            // 다른 지도 앱에서도 내 위치는 파란 점이다.
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: _shadow,
          ),
        ),
      ),
    );
  }
}
