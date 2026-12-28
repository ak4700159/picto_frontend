import 'package:get/get.dart';
import 'package:picto_frontend/push_notification.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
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

class LoginViewModel extends GetxController {
  // 서버의 응답을 기다리는 중
  final RxBool loading = false.obs;

  Future<void> login({required String email, required String password}) async {
    if (loading.value) return;
    loading.value = true;
    try {
      await UserManagerApi().signin(email, password);
      await enterApp();
    } catch (e) {
      showErrorPopup(errorMessage(e, "로그인하지 못했습니다. 잠시 후 다시 시도해주세요."));
    } finally {
      loading.value = false;
    }
  }

  /// 로그인한 사용자의 정보를 불러오고 지도 화면으로 이동한다.
  Future<void> enterApp() async {
    final info = await UserManagerApi().getMyInfo();
    Get.find<SelectionBarViewModel>().convertFromJson(info["filter"]);
    Get.find<TagSelectionViewModel>().initTags(info["tags"]);
    Get.find<ProfileViewModel>().convertFromJson(info["user"]);
    await Future.wait([
      Get.find<FolderViewModel>().resetFolder(),
      Get.find<ChatbotViewModel>().load(),
      Get.find<ComfyuiViewModel>().load(),
    ]);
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
  /// 탈퇴했으면 [withdrawn]을 켜서 기기에 저장한 대화와 편집 결과도 지운다.
  void leaveApp({bool withdrawn = false}) {
    PushNotification.onLeave();
    Get.find<SessionSocket>().disconnectWebSocket();
    Get.find<FolderViewModel>().clear();
    Get.find<GoogleMapViewModel>().clear();
    Get.find<CalendarViewModel>().clear();
    Get.find<ChatbotViewModel>().clear(deleteSaved: withdrawn);
    Get.find<ComfyuiViewModel>().clear(deleteSaved: withdrawn);
    Get.find<UploadViewModel>().clear();
    Get.find<SelectionBarViewModel>().clear();
    Get.find<TagSelectionViewModel>().clear();
    Get.find<FolderSelectionViewModel>().clear();
    Get.find<FolderInvitationViewModel>().clear();
    PhotoStoreApi().clearCache();
    Get.offAllNamed('/login');
  }
}
