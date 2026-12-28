import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/photo_caption.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';
import 'package:picto_frontend/widgets/section_title.dart';

/// 마커 하나로 묶인 사진과 그 근처의 다른 사진을 보여준다.
void showPlacePhotos(List<Photo> photos) {
  showPictoSheet(expand: true, builder: (context) => _PlacePhotos(photos: photos));
}

class _PlacePhotos extends StatefulWidget {
  const _PlacePhotos({required this.photos});

  final List<Photo> photos;

  @override
  State<_PlacePhotos> createState() => _PlacePhotosState();
}

class _PlacePhotosState extends State<_PlacePhotos> {
  late Future<List<Photo>?> _nearby = _findNearby();

  /// 묶인 사진들과 같은 지역의 다른 사진. 불러오지 못했으면 null
  Future<List<Photo>?> _findNearby() async {
    final step = Get.find<GoogleMapViewModel>().currentStep;
    final depth = switch (step) {
      "large" => 1,
      "middle" => 2,
      _ => 3,
    };
    // 지역 이름 -> 그 지역의 사진 하나
    final regions = <String, int>{};
    for (final photo in widget.photos) {
      // 주소를 모르는 사진은 "위치 정보 없음"처럼 지역 이름이 없다.
      if (photo.location == unknownLocation) continue;
      final name = photo.location.split(' ').take(depth).join(' ');
      regions.putIfAbsent(name, () => photo.photoId);
    }
    if (regions.isEmpty) return [];

    final results = await Future.wait(regions.values.map((photoId) async {
      try {
        return await PhotoManagerApi().getPhotosInSameRegion(
          photoId: photoId,
          locationType: step,
          count: 10,
        );
      } on DioException {
        return null;
      }
    }));
    // 한 지역을 불러오지 못해도 나머지는 보여준다.
    final loaded = results.nonNulls;
    if (loaded.isEmpty) return null;
    return loaded.expand((photos) => photos).toSet().difference(widget.photos.toSet()).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // 여기에서 연 사진을 삭제하고 돌아오면 목록에서도 뺀다.
      final removed = Get.find<GoogleMapViewModel>().removedPhotoIds.toSet();
      List<Photo> remaining(List<Photo> photos) =>
          photos.where((photo) => !removed.contains(photo.photoId)).toList();
      final photos = remaining(widget.photos);
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SectionTitle(
              "이곳의 사진",
              count: photos.length,
              padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 12),
            ),
          ),
          SliverToBoxAdapter(child: _PhotoRow(photos: photos)),
          const SliverToBoxAdapter(child: SectionTitle("근처의 다른 사진")),
          FutureBuilder(
            future: _nearby,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SliverToBoxAdapter(child: LoadingView());
              }
              final nearby = snapshot.data;
              if (nearby == null) {
                return SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.wifi_off,
                    title: "근처 사진을 불러오지 못했어요",
                    action: OutlinedButton(
                      onPressed: () => setState(() {
                        _nearby = _findNearby();
                      }),
                      child: const Text("다시 시도"),
                    ),
                  ),
                );
              }
              if (nearby.isEmpty) {
                return const SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.photo_library_outlined,
                    title: "근처에 다른 사진이 없어요",
                    message: "기간을 늘리거나 태그를 더하면 더 많은 사진을 볼 수 있어요.",
                  ),
                );
              }
              return _PhotoGrid(photos: remaining(nearby));
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
        ],
      );
    });
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.photos});

  final List<Photo> photos;

  static const _photoSize = 168.0;

  @override
  Widget build(BuildContext context) {
    // 사진 아래 두 줄의 글자가 커지면 목록도 그만큼 높아진다.
    final captionHeight = MediaQuery.textScalerOf(context).scale(14) / 14 * 40;
    return SizedBox(
      height: _photoSize + 8 + captionHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: pagePadding),
        itemCount: photos.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final photo = photos[index];
          return MergeSemantics(
            child: SizedBox(
              width: _photoSize,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  SizedBox.square(
                    dimension: _photoSize,
                    child: PhotoThumbnail(
                      photoId: photo.photoId,
                      size: PhotoSize.preview,
                      onTap: () => openPhoto(photo),
                    ),
                  ),
                  PhotoCaption(photo: photo),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.photos});

  final List<Photo> photos;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 140,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: photos.length,
        itemBuilder: (context, index) {
          final photo = photos[index];
          return Semantics(
            label: photo.location.split(' ').take(3).join(' '),
            child: PhotoThumbnail(photoId: photo.photoId, onTap: () => openPhoto(photo)),
          );
        },
      ),
    );
  }
}
