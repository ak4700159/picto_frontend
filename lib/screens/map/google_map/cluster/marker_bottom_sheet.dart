import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';
import 'package:picto_frontend/utils/functions.dart';

class MarkerListBottomSheet extends StatefulWidget {
  final List<PictoMarker> markers;

  const MarkerListBottomSheet({required this.markers, super.key});

  @override
  State<MarkerListBottomSheet> createState() => _MarkerListBottomSheetState();
}

class _MarkerListBottomSheetState extends State<MarkerListBottomSheet> {
  double progress = 0.0;
  bool loadingComplete = false;
  List<PictoMarker> aroundPhotos = [];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    aroundPhotos = await _findAroundPhotos();
    if (mounted) setState(() => loadingComplete = true);
  }

  // 묶인 사진들과 같은 지역의 다른 사진 찾기
  Future<List<PictoMarker>> _findAroundPhotos() async {
    final step = Get.find<GoogleMapViewModel>().currentStep;
    final depth = switch (step) {
      "large" => 0,
      "middle" => 1,
      _ => 2,
    };
    // 지역 이름 -> 그 지역의 사진 하나
    final regions = <String, int>{};
    for (final marker in widget.markers) {
      // 주소를 모르는 사진은 "위치 정보 없음"처럼 지역 이름이 없다.
      if (marker.photo.location == unknownLocation) continue;
      final name = marker.photo.location.split(' ').take(depth + 1).join(' ');
      regions.putIfAbsent(name, () => marker.photo.photoId);
    }

    final photos = await Future.wait(regions.values.map((photoId) async {
      try {
        return await PhotoManagerApi().getPhotosInSameRegion(
          photoId: photoId,
          locationType: step,
          count: 10,
        );
      } on DioException {
        // 한 지역을 불러오지 못해도 나머지는 보여준다.
        return [];
      }
    }));
    return photos
        .expand((photos) => photos)
        .map((photo) => PictoMarker(photo: photo, type: PictoMarkerType.aroundPhoto))
        .toSet()
        .difference(widget.markers.toSet())
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!loadingComplete) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "사진을 불러오는 중입니다...",
              style: TextStyle(
                fontFamily: "NotoSansKR",
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),
            LinearProgressIndicator(
              borderRadius: BorderRadius.circular(30),
              value: progress,
              color: Colors.white,
              minHeight: 20,
            ),
            const SizedBox(height: 10),
            Text(
              "${(progress * 100).toStringAsFixed(1)}%",
              style: TextStyle(
                fontFamily: "NotoSansKR",
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          flex: 1,
          child: Container(
            margin: EdgeInsets.only(left: 100, right: 100, bottom: 13),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
        Expanded(
          flex: 30,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  margin: EdgeInsets.all(16),
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      border: BorderDirectional(
                          bottom: BorderSide(width: 2, color: Colors.grey.shade300))),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        color: PictoColors.primary,
                      ),
                      Text(
                        "  대표 사진",
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: "NotoSansKR",
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.35,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.markers.length,
                    itemBuilder: (context, index) {
                      final marker = widget.markers[index];
                      return Align(
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          onTap: () => openPhoto(marker.photo),
                          child: SizedBox(
                            width: MediaQuery.sizeOf(context).height * 0.3,
                            height: MediaQuery.sizeOf(context).height * 0.5,
                            child: Column(
                              children: [
                                SizedBox(
                                  width: MediaQuery.sizeOf(context).height * 0.3,
                                  height: MediaQuery.sizeOf(context).height * 0.3,
                                  child: PhotoThumbnail(photoId: marker.photo.photoId),
                                ),
                                Text(
                                  marker.photo.location.split(' ').take(3).join(' '),
                                  style: TextStyle(
                                    fontFamily: "NotoSansKR",
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                Text(
                                  formatDateKorean(marker.photo.updateDatetime ?? 0)
                                      .substring(0, "0000년 00월 00일".length),
                                  style: TextStyle(
                                    fontFamily: "NotoSansKR",
                                    fontSize: 10,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  margin: EdgeInsets.all(16),
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      border: BorderDirectional(
                          bottom: BorderSide(width: 2, color: Colors.grey.shade300))),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        color: Colors.blue,
                      ),
                      Text(
                        "   주변 사진",
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: "NotoSansKR",
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.4,
                  child: GridView.builder(
                    scrollDirection: Axis.horizontal,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, // 2행
                      childAspectRatio: 1.1,
                    ),
                    itemCount: aroundPhotos.length,
                    itemBuilder: (context, index) {
                      final marker = aroundPhotos[index];
                      return Align(
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          onTap: () => openPhoto(marker.photo),
                          child: Container(
                            margin: EdgeInsets.all(4),
                            decoration: BoxDecoration(color: Colors.white, boxShadow: [
                              BoxShadow(color: Colors.grey, blurRadius: 1, spreadRadius: 0.5)
                            ]),
                            width: MediaQuery.sizeOf(context).width * 0.8,
                            child: Column(
                              children: [
                                SizedBox(
                                  width: MediaQuery.sizeOf(context).height * 0.17,
                                  height: MediaQuery.sizeOf(context).height * 0.17,
                                  child: PhotoThumbnail(photoId: marker.photo.photoId),
                                ),
                                Text(
                                  marker.photo.location.split(' ').take(3).join(' '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: "NotoSansKR",
                                    fontSize: 9,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  height: 20,
                )
              ],
            ),
          ),
        ),
      ],
    );
  }
}
