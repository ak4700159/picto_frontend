import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class MapViewModel extends GetxController {
  static const comfyuiIndex = 1;
  static const mapIndex = 2;

  // 0: 챗봇, 1: 사진 편집, 2: 지도, 3: 폴더, 4: 프로필
  final RxInt navigationBarCurrentIndex = mapIndex.obs;

  void changeNavigationBarIndex(int index) {
    // 사진 편집 화면을 떠나면 고르던 사진을 비운다.
    if (navigationBarCurrentIndex.value == comfyuiIndex && index != comfyuiIndex) {
      Get.find<ComfyuiViewModel>().reset();
    }
    navigationBarCurrentIndex.value = index;
  }

  // 열려 있는 창을 닫고 현재 위치를 저장한다. 나중에 이 위치로 사진을 올릴 수 있다.
  Future<void> sendFrame() async {
    final position = Get.find<GoogleMapViewModel>().currentPosition.value;
    if (position == null) return;
    Get.back();
    final isCurrent = AuthSession().watchLogin();
    try {
      await PhotoStoreApi().saveFrame(UploadRequest(
        userId: UserManagerApi().ownerId!,
        lat: position.latitude,
        lng: position.longitude,
        frameActive: true,
        sharedActive: false,
      ));
      if (isCurrent()) showMsgPopup("위치를 저장했습니다.");
    } on DioException catch (e) {
      if (isCurrent()) showErrorPopup(errorMessage(e, "위치를 저장하지 못했습니다."));
    }
  }
}
