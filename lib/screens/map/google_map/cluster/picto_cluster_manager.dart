import 'package:get/get.dart';
import 'package:google_maps_cluster_manager_2/google_maps_cluster_manager_2.dart' as cluster;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/screens/map/google_map/cluster/marker_bottom_sheet.dart';
import 'package:picto_frontend/screens/map/google_map/cluster/picto_cluster_item.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/info_window.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';

/// 지도에서 가까이 있는 사진을 마커 하나로 묶는다.
class PictoClusterManager {
  /// 지금 화면에 보이는 사진을 묶어서 구글 지도 마커로 만든다.
  Future<Set<Marker>> buildMarkers(Iterable<PictoMarker> photos, {required int mapId}) async {
    final manager = cluster.ClusterManager<PictoItem>(
      photos.map(PictoItem.new).toList(),
      (_) {}, // 만든 마커는 아래에서 직접 돌려준다.
      levels: [1, 4.25, 6.75, 8.25, 11.5, 14.5, 16.5, 18.5, 20.0], // 클러스터 해상도 단계 지정
      // 보이는 지도 밖으로 더 그릴 비율. 위쪽 버튼과 아래 메뉴 뒤에 놓인 사진도 그린다.
      extraPercent: 0.2,
    );
    await manager.setMapId(mapId, withUpdate: false);
    final clusters = await manager.getMarkers();
    return (await Future.wait(clusters.map(_buildMarker))).toSet();
  }

  Future<Marker> _buildMarker(cluster.Cluster<PictoItem> cluster) async {
    // 좋아요를 가장 많이 받은 사진을 대표로 보여준다.
    final markers = cluster.items.map((item) => item.pictoMarker).toList()
      ..sort((a, b) {
        final byLikes = b.photo.likes.compareTo(a.photo.likes);
        return byLikes != 0 ? byLikes : b.photo.photoId.compareTo(a.photo.photoId);
      });
    final mostLiked = markers.first;
    return mostLiked.toGoogleMarker(
      count: markers.length,
      onTap: () => markers.length > 1
          ? showPlacePhotos(markers.map((marker) => marker.photo).toList())
          : Get.find<GoogleMapViewModel>().showInfoWindow(
              PhotoInfoWindow(photo: mostLiked.photo),
              LatLng(mostLiked.photo.lat, mostLiked.photo.lng),
            ),
    );
  }
}
