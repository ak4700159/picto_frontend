import 'package:custom_info_window/custom_info_window.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/screens/location_bottom_sheet.dart';
import 'package:picto_frontend/screens/map/top_box.dart';

import '../../../../config/app_config.dart';
import '../selection_bar.dart';
import 'google_map_view_model.dart';

class CustomGoogleMap extends StatelessWidget {
  const CustomGoogleMap({super.key});

  @override
  Widget build(BuildContext context) {
    final googleMapViewModel = Get.find<GoogleMapViewModel>();
    return Stack(
      children: [
        // 메인 지도 설정
        Obx(
          () => GoogleMap(
            // 줌 컨트로 버튼 포함 여부
            zoomControlsEnabled: false,
            // 나침반 표시 여부
            compassEnabled: false,
            // 지도 기울이기 허용 여부
            tiltGesturesEnabled: false,
            mapType: MapType.normal,
            initialCameraPosition: googleMapViewModel.currentCameraPos,
            onMapCreated: googleMapViewModel.onMapCreated,
            style: googleMapViewModel.mapStyle,
            // 카메라 움직일 때마다 실행되는 콜백 함수
            onCameraMove: googleMapViewModel.onCameraMove,
            // 카메라 이동이 멈출 때 실행되는 콜백 함수
            onCameraIdle: googleMapViewModel.onCameraIdle,
            markers: Set<Marker>.of(googleMapViewModel.currentMarkers),
            minMaxZoomPreference: MinMaxZoomPreference(2, 20),
            // 3D 건물 표현
            buildingsEnabled: false,
            onTap: googleMapViewModel.onTap,
            // 내 주변 사진을 보여주는 범위
            circles: {
              if (googleMapViewModel.currentPosition.value case final position?)
                Circle(
                  circleId: const CircleId("user_area"),
                  center: position,
                  radius: GoogleMapViewModel.aroundRadius,
                  fillColor: Colors.transparent,
                  strokeColor: AppConfig.mainColor,
                  strokeWidth: 1,
                ),
            },
          ),
        ),
        // 위젯 정보 표시
        CustomInfoWindow(
          controller: googleMapViewModel.customInfoWindowController,
          height: 55,
          width: 75,
          offset: 20,
        ),
        // 상단 위젯
        Column(
          children: [
            TopBox(size: 0.05),
            SelectionBar(),
          ],
        ),
        // 하단 Floating buttons
        Positioned(
          bottom: MediaQuery.sizeOf(context).height * 0.1,
          left: MediaQuery.sizeOf(context).width * 0.85,
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width * 0.15,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _getBottomRightFloatingButtons(context),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _getBottomRightFloatingButtons(BuildContext context) {
    return [
      // 이미지 재로딩 -> 마커 리셋
      Padding(
        padding: const EdgeInsets.all(4.0),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.06,
          child: FloatingActionButton(
            onPressed: () => Get.find<GoogleMapViewModel>().refreshMap(),
            backgroundColor: AppConfig.mainColor,
            heroTag: "reload",
            child: Icon(
              Icons.restart_alt,
              color: AppConfig.backgroundColor,
              size: 30,
            ),
          ),
        ),
      ),
      // 사진 공유
      Padding(
        padding: const EdgeInsets.all(4.0),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.06,
          width: 56,
          child: Material(
            color: Colors.blueAccent,
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: PopupMenuButton(
              tooltip: "사진 업로드와 위치 저장",
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              menuPadding: EdgeInsets.all(4),
              color: Colors.white,
              icon: Icon(
                Icons.add,
                color: Colors.white,
              ),
              itemBuilder: (context) => <PopupMenuItem>[
                PopupMenuItem(
                  onTap: () => Get.toNamed('/upload'),
                  child: Text(
                    "사진 업로드",
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w700),
                  ),
                ),
                PopupMenuItem(
                  // 액자 걸기 -> 위치 저장
                  onTap: () => showLocationBottomSheet(context),
                  child: Text(
                    "위치 저장하기",
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      // 캘린더 이동
      Padding(
        padding: const EdgeInsets.all(4.0),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.06,
          child: FloatingActionButton(
            onPressed: () => Get.toNamed('/calendar'),
            backgroundColor: Colors.teal,
            heroTag: "calendar",
            child: Icon(
              Icons.newspaper_outlined,
              color: AppConfig.backgroundColor,
              size: 30,
            ),
          ),
        ),
      ),
    ];
  }
}
