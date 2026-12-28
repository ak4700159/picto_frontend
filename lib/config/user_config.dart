import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 지도에 보여줄 사진의 종류. 기기에 저장하며, 처음에는 모두 보여준다.
class UserConfig extends GetxController {
  final RxBool showFolderPhotos = true.obs;
  final RxBool showAroundPhotos = true.obs;
  final RxBool showMyPhotos = true.obs;
  final RxBool showRepresentativePhotos = true.obs;

  late final Map<String, RxBool> _settings = {
    "showFolderPhotos": showFolderPhotos,
    "showAroundPhotos": showAroundPhotos,
    "showMyPhotos": showMyPhotos,
    "showRepresentativePhotos": showRepresentativePhotos,
  };

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    _settings.forEach((key, setting) => setting.value = preferences.getBool(key) ?? true);
  }

  Future<void> toggle(RxBool setting) async {
    setting.toggle();
    final preferences = await SharedPreferences.getInstance();
    final key = _settings.keys.firstWhere((key) => identical(_settings[key], setting));
    await preferences.setBool(key, setting.value);
  }

  // 보여주기로 한 사진의 종류
  Set<PictoMarkerType> getMarkerFilter() => {
        if (showMyPhotos.value) PictoMarkerType.userPhoto,
        if (showAroundPhotos.value) PictoMarkerType.aroundPhoto,
        if (showFolderPhotos.value) PictoMarkerType.folderPhoto,
        if (showRepresentativePhotos.value) PictoMarkerType.representativePhoto,
      };
}
