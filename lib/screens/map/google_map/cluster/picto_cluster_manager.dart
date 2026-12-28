import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_cluster_manager_2/google_maps_cluster_manager_2.dart' as cluster;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/map/google_map/cluster/marker_bottom_sheet.dart';
import 'package:picto_frontend/screens/map/google_map/cluster/picto_cluster_item.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';

/// 지도에서 가까이 있는 사진을 마커 하나로 묶는다.
class PictoClusterManager {
  /// 지금 화면에 보이는 사진을 묶어서 구글 지도 마커로 만든다.
  Future<Set<Marker>> buildMarkers(Iterable<PictoMarker> photos, {required int mapId}) async {
    final manager = cluster.ClusterManager<PictoItem>(
      photos.map(PictoItem.new).toList(),
      (_) {}, // 만든 마커는 아래에서 직접 돌려준다.
      levels: [1, 4.25, 6.75, 8.25, 11.5, 14.5, 16.5, 18.5, 20.0], // 클러스터 해상도 단계 지정
      stopClusteringZoom: 18,
      extraPercent: 0.05, // 외곽 추가 거리 비율
    );
    await manager.setMapId(mapId, withUpdate: false);
    final clusters = await manager.getMarkers();
    return (await Future.wait(clusters.map(_buildMarker))).toSet();
  }

  Future<Marker> _buildMarker(cluster.Cluster<PictoItem> cluster) async {
    final photos = cluster.items.map((item) => item.pictoMarker).toList();
    // 좋아요를 가장 많이 받은 사진을 대표로 보여준다.
    final mostLiked = photos.reduce((a, b) => a.photo.likes > b.photo.likes ? a : b);
    mostLiked.imageData ??= await PhotoStoreApi().downloadPhoto(
      photoId: mostLiked.photo.photoId,
      scale: 0.3,
    );
    return mostLiked.toGoogleMarker(
      onTap: () => photos.length > 1 ? _openClusterBottomSheet(photos) : _showInfoWindow(mostLiked),
    );
  }

  void _openClusterBottomSheet(List<PictoMarker> markers) {
    Get.bottomSheet(
      Builder(
        builder: (context) {
          return Container(
            padding: EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            height: context.mediaQuery.size.height * 0.8,
            width: context.mediaQuery.size.width,
            child: MarkerListBottomSheet(markers: markers),
          );
        },
      ),
      isScrollControlled: true,
    );
  }

  void _showInfoWindow(PictoMarker marker) {
    Get.find<GoogleMapViewModel>().customInfoWindowController.addInfoWindow?.call(
          Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SizedBox(
                height: 25,
                child: FloatingActionButton(
                  backgroundColor: AppConfig.mainColor,
                  onPressed: () => openPhoto(marker.photo),
                  child: Text(
                    "상세 보기",
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          LatLng(marker.photo.lat, marker.photo.lng),
        );
  }
}
