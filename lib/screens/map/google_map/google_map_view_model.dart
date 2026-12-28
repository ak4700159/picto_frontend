import 'dart:async';

import 'package:custom_info_window/custom_info_window.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/config/user_config.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/cluster/picto_cluster_manager.dart';
import 'package:picto_frontend/screens/map/google_map/marker/info_window.dart';
import 'package:picto_frontend/screens/map/google_map/marker/marker_widget.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/utils/distance.dart';
import 'package:picto_frontend/utils/popup.dart';

class GoogleMapViewModel extends GetxController {
  // 현재 위치를 모를 때 지도를 여는 곳(서울시청)
  static const LatLng _defaultPosition = LatLng(37.5666, 126.9784);

  // 내가 이만큼(m) 움직이면 내 주변 사진을 다시 불러온다.
  static const double _reloadDistance = 500;

  // 이 시간이 지나면 새로 올라온 사진이 있을 수 있으므로 다시 불러온다.
  static const Duration _maxAge = Duration(minutes: 1);

  // 내 주변 사진을 보여주는 반경(m)
  static const double aroundRadius = 5000;

  // 마커를 누르면 그 위에 뜨는 작은 창
  final CustomInfoWindowController customInfoWindowController = CustomInfoWindowController();
  final PictoClusterManager _clusterManager = PictoClusterManager();
  GoogleMapController? _googleMapController;
  StreamSubscription<Position>? _positionStreamSubscription;
  String? mapStyle;

  // 현재 위치. 위치 권한이 없거나 아직 찾지 못했으면 null
  final Rxn<LatLng> currentPosition = Rxn<LatLng>();

  LatLng get positionOrDefault => currentPosition.value ?? _defaultPosition;

  // 지도가 보고 있는 곳
  late CameraPosition currentCameraPos = CameraPosition(target: positionOrDefault, zoom: 14);

  // 보여줄 사진의 종류(_photoSource) -> 마지막으로 불러온 시각
  final Map<String, DateTime> _loadedAt = {};
  LatLng? _aroundCenter;

  // 서버에서 받은 사진
  Set<PictoMarker> _aroundPhotos = {};
  final Map<String, Set<PictoMarker>> _representativePhotos = {};

  // 앱을 켠 뒤에 삭제한 사진
  final RxSet<int> removedPhotoIds = <int>{}.obs;

  // 지도에 보이는 마커
  final RxSet<Marker> currentMarkers = <Marker>{}.obs;
  BitmapDescriptor? _userIcon;

  // 사진을 불러와 그리고 있는 일의 수
  final RxInt _loadingCount = 0.obs;

  bool get isLoading => _loadingCount.value > 0;

  // 필터를 바꾸거나 로그아웃하면 늘어난다. 그 전에 보낸 요청의 결과는 버린다.
  int _generation = 0;

  // 늦게 그린 마커가 새 마커를 덮어쓰지 않도록 그릴 때마다 번호를 매긴다.
  int _lastShow = 0;

  /// 확대한 정도에 따라 대표 사진을 뽑는 지역의 크기가 달라진다.
  /// large: 도/특별시/광역시, middle: 시/군/구, small: 읍/면/동
  String get currentStep {
    if (currentCameraPos.zoom < 7) return "large";
    if (currentCameraPos.zoom < 12) return "middle";
    return "small";
  }

  // 내 위치 근처를 확대해서 보고 있으면 대표 사진 대신 내 주변 사진을 보여준다.
  bool get _showsAroundPhotos {
    final position = currentPosition.value;
    return currentStep == "small" &&
        position != null &&
        distance(currentCameraPos.target, position) < aroundRadius;
  }

  // 서버에서 받을 사진은 보고 있는 곳이 아니라 이 값에 따라서만 달라진다.
  String get _photoSource => _showsAroundPhotos ? "around" : currentStep;

  @override
  void onInit() {
    super.onInit();
    rootBundle.loadString('assets/map_styles/map_style.json').then((style) => mapStyle = style);
  }

  @override
  void onClose() {
    _positionStreamSubscription?.cancel();
    super.onClose();
  }

  // ---------- 현재 위치 ----------

  /// 현재 위치를 찾고, 위치가 바뀔 때마다 지도에 반영한다.
  /// 위치를 쓸 수 없으면 아무 일도 하지 않으므로 지도는 기본 위치에서 열린다.
  Future<void> startLocationTracking() async {
    if (_positionStreamSubscription != null) return;
    try {
      if (!await _canUseLocation()) return;
      final position = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)),
          );
      _onPositionChanged(position);
    } catch (_) {
      // 아직 위치를 찾지 못한 경우. 찾는 대로 아래 구독으로 받는다.
    }
    _positionStreamSubscription = Geolocator.getPositionStream().listen(
      _onPositionChanged,
      onError: (_) {}, // 위치 기능을 끄면 마지막 위치를 그대로 쓴다.
    );
  }

  Future<bool> _canUseLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  void _onPositionChanged(Position position) {
    final isFirst = currentPosition.value == null;
    currentPosition.value = LatLng(position.latitude, position.longitude);
    if (isFirst) moveCurrentPos();
    _updateUserMarker();
    if (_googleMapController != null && _showsAroundPhotos && _leftAroundCenter) loadPhotos();
  }

  // 현재 위치로 이동
  Future<void> moveCurrentPos() async {
    if (currentPosition.value == null) await startLocationTracking();
    final position = currentPosition.value;
    if (position == null) {
      showErrorPopup("현재 위치를 알 수 없습니다. 위치 권한을 확인해주세요.");
      return;
    }
    final controller = _googleMapController;
    if (controller == null) {
      // 지도를 열 때 이 위치에서 시작한다.
      currentCameraPos = CameraPosition(target: position, zoom: currentCameraPos.zoom);
      return;
    }
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: position, zoom: 17)),
    );
  }

  Future<void> _updateUserMarker() async {
    final position = currentPosition.value;
    if (position == null) return;
    final icon = _userIcon ??= await drawMarker(const UserMarkerWidget());
    currentMarkers.removeWhere((marker) => marker.markerId.value == "user");
    currentMarkers.add(
      Marker(
        markerId: const MarkerId("user"),
        position: position,
        icon: icon,
        anchor: const Offset(0.5, 0.5),
        consumeTapEvents: true,
        onTap: () => showInfoWindow(const PositionInfoWindow(), position),
      ),
    );
  }

  // ---------- 지도 이벤트 ----------

  // 지도 화면을 열 때마다 호출
  void onMapCreated(GoogleMapController controller) {
    _googleMapController = controller;
    customInfoWindowController.googleMapController = controller;
    _updateUserMarker();
    onCameraIdle();
  }

  // 지도 화면을 닫을 때마다 호출. 없어진 지도를 움직이거나 그 위에 창을 띄우지 않게 한다.
  void onMapClosed() {
    _googleMapController = null;
    customInfoWindowController.dispose();
  }

  // 화면을 움직이는 동안 호출
  void onCameraMove(CameraPosition position) {
    // 확대하거나 축소하면 사진이 다시 묶여서, 작은 창이 가리키던 마커가 없어질 수 있다.
    if (position.zoom != currentCameraPos.zoom) hideInfoWindow();
    currentCameraPos = position;
    customInfoWindowController.onCameraMove?.call();
  }

  // 움직임이 끝났을 때 호출
  void onCameraIdle() {
    _needsLoad ? loadPhotos() : _showPhotos();
  }

  bool get _needsLoad {
    final loadedAt = _loadedAt[_photoSource];
    if (loadedAt == null || DateTime.now().difference(loadedAt) > _maxAge) return true;
    return _showsAroundPhotos && _leftAroundCenter;
  }

  // 내 주변 사진을 불러온 곳에서 멀어졌는지
  bool get _leftAroundCenter {
    final center = _aroundCenter;
    final position = currentPosition.value;
    return center != null && position != null && distance(center, position) > _reloadDistance;
  }

  // ---------- 마커 위의 작은 창 ----------

  // 화면 끝에 있는 마커의 창이 잘리지 않도록 마커를 가운데로 옮긴다.
  void showInfoWindow(Widget window, LatLng position) {
    customInfoWindowController.addInfoWindow?.call(window, position);
    _googleMapController?.animateCamera(CameraUpdate.newLatLng(position));
  }

  void hideInfoWindow() => customInfoWindowController.hideInfoWindow?.call();

  // ---------- 사진 ----------

  /// 보고 있는 화면에 맞는 사진을 서버에서 불러와 지도에 보여준다.
  /// 지도를 움직일 때마다 오류 창이 뜨지 않도록, 직접 새로고침할 때만 [showError]를 켠다.
  Future<void> loadPhotos({bool showError = false}) => _whileLoading(() async {
        await _fetchPhotos(showError: showError);
        await _showPhotos();
      });

  Future<void> _whileLoading(Future<void> Function() task) async {
    _loadingCount.value++;
    try {
      await task();
    } finally {
      _loadingCount.value--;
    }
  }

  Future<void> _fetchPhotos({required bool showError}) async {
    final generation = _generation;
    final step = currentStep;
    final source = _photoSource;
    _loadedAt[source] = DateTime.now();
    try {
      if (source == "around") {
        _aroundCenter = currentPosition.value;
        final photos = await PhotoManagerApi().getAroundPhotos();
        if (generation != _generation) return;
        _aroundPhotos = _toMarkers(photos, PictoMarkerType.aroundPhoto, _aroundPhotos);
      } else {
        final photos = await PhotoManagerApi().getRepresentative(locationType: step, count: 1);
        if (generation != _generation) return;
        _representativePhotos[step] = _toMarkers(
          photos,
          PictoMarkerType.representativePhoto,
          _representativePhotos[step] ?? {},
        );
      }
    } on DioException catch (e) {
      // 다음에 화면을 움직이면 다시 불러온다.
      if (generation != _generation) return;
      _loadedAt.remove(source);
      if (showError) showErrorPopup(errorMessage(e, "사진을 불러오지 못했습니다."));
    }
  }

  // 지도에 그린 그림을 다시 쓰기 위해 같은 사진의 마커는 그대로 둔다.
  Set<PictoMarker> _toMarkers(List<Photo> photos, PictoMarkerType type, Set<PictoMarker> previous) {
    return photos.map((photo) {
      final marker = PictoMarker(photo: photo, type: type);
      return (previous.lookup(marker) ?? marker)..photo = photo;
    }).toSet();
  }

  // 받아 둔 사진 가운데 화면에 보이는 것을 마커로 그린다.
  Future<void> _showPhotos() async {
    final controller = _googleMapController;
    if (controller == null) return;
    final show = ++_lastShow;
    final visibleTypes = Get.find<UserConfig>().getMarkerFilter();
    final photos = {
      // 내가 공유한 사진과 폴더의 사진은 주변 사진으로도 오므로, 먼저 넣어 제 종류로 보여준다.
      for (final folder in Get.find<FolderViewModel>().folders.values) ...folder.markers,
      ...?(_showsAroundPhotos ? _aroundPhotos : _representativePhotos[currentStep]),
    }.where((marker) => visibleTypes.contains(marker.type));

    final Set<Marker> markers;
    try {
      markers = await _clusterManager.buildMarkers(photos, mapId: controller.mapId);
    } catch (_) {
      // 그리는 사이에 지도 화면이 닫힌 경우. 다시 열 때 새로 그린다.
      return;
    }
    if (show != _lastShow) return;
    currentMarkers.assignAll({
      ...currentMarkers.where((marker) => marker.markerId.value == "user"),
      ...markers,
    });
  }

  // 정렬, 기간, 태그를 바꾸면 이전 조건으로 받은 사진을 버리고 다시 불러온다.
  Future<void> applyFilter() async {
    _dropPhotos();
    await loadPhotos(showError: true);
  }

  // 로그아웃하면 서버에서 받은 사진을 비운다.
  void clear() {
    _lastShow++;
    _dropPhotos();
    currentMarkers.removeWhere((marker) => marker.markerId.value != "user");
  }

  void _dropPhotos() {
    hideInfoWindow();
    _generation++;
    _aroundPhotos.clear();
    _representativePhotos.clear();
    _loadedAt.clear();
  }

  // 근처에서 새로 공유된 사진 추가
  void addSharedPhoto(Photo photo) {
    _aroundPhotos.add(PictoMarker(photo: photo, type: PictoMarkerType.aroundPhoto));
    _showPhotos();
  }

  // 삭제한 사진을 지도와, 지도에서 열어 둔 사진 목록에서 뺀다.
  void removePhoto(int photoId) {
    hideInfoWindow();
    removedPhotoIds.add(photoId);
    for (final photos in [_aroundPhotos, ..._representativePhotos.values]) {
      photos.removeWhere((marker) => marker.photo.photoId == photoId);
    }
    _showPhotos();
  }

  // 폴더와 지도의 사진을 서버와 맞춘다.
  Future<void> refreshMap() => _whileLoading(() async {
        try {
          await Get.find<FolderViewModel>().resetFolder();
        } on DioException {
          // 서버에 연결할 수 없으면 아래에서 사진을 불러올 때 알린다.
        }
        await applyFilter();
      });
}
