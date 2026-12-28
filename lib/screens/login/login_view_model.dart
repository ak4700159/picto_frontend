import 'package:get/get.dart';
import 'package:picto_frontend/push_notification.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/main_frame_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/selection_bar_view_model.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/session_scheduler_service/session_socket.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

enum LoginStatus { idle, loading, failed }

class LoginViewModel extends GetxController {
  final RxBool isPasswordVisible = true.obs;
  final RxString passwd = "".obs;
  final RxString email = "".obs;
  final Rx<LoginStatus> loginStatus = LoginStatus.idle.obs;
  final RxInt sliderIdx = 0.obs;
  final RxInt guideSliderIdx = 0.obs;

  void togglePasswordVisible() {
    isPasswordVisible.toggle();
  }

  Future<void> login() async {
    if (loginStatus.value == LoginStatus.loading) return;
    loginStatus.value = LoginStatus.loading;
    try {
      await UserManagerApi().signin(email.value, passwd.value);
      await enterApp();
      loginStatus.value = LoginStatus.idle;
    } catch (e) {
      loginStatus.value = LoginStatus.failed;
      showErrorPopup(errorMessage(e, "로그인하지 못했습니다. 잠시 후 다시 시도해주세요."));
    }
  }

  /// 로그인한 사용자의 정보를 불러오고 지도 화면으로 이동한다.
  Future<void> enterApp() async {
    final info = await UserManagerApi().getMyInfo();
    Get.find<SelectionBarViewModel>().convertFromJson(info["filter"]);
    Get.find<TagSelectionViewModel>().initTags(info["tags"]);
    Get.find<ProfileViewModel>().convertFromJson(info["user"]);
    await Get.find<FolderViewModel>().resetFolder();
    Get.find<SessionSocket>().connectWebSocket();
    Get.find<MapViewModel>().navigationBarCurrentIndex.value = MapViewModel.mapIndex;
    Get.offAllNamed('/map');
    PushNotification.onAppReady();
  }

  Future<void> logout() async {
    // 이 기기로 오는 초대 알림을 끈다.
    await PushNotification.unregister();
    await AuthSession().clear();
    leaveApp();
  }

  /// 로그인 화면으로 돌아간다. 다른 계정으로 로그인해도 이전 계정의 내용이 보이지 않게 모두 비운다.
  void leaveApp() {
    PushNotification.onLeave();
    Get.find<SessionSocket>().disconnectWebSocket();
    Get.find<FolderViewModel>().clear();
    Get.find<GoogleMapViewModel>().clear();
    Get.find<CalendarViewModel>().clear();
    Get.find<ComfyuiViewModel>().reset();
    Get.find<UploadViewModel>().removeSelectedPhoto();
    PhotoStoreApi().clearCache();
    email.value = "";
    passwd.value = "";
    Get.offAllNamed('/login');
  }
}
