import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/user_config.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/main_frame_view_model.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_view_model.dart';

import '../screens/calendar/calendar_view_model.dart';
import '../screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import '../screens/login/login_view_model.dart';
import '../screens/login/sub_screen/register_view_model.dart';
import '../screens/map/google_map/google_map_view_model.dart';
import '../screens/map/selection_bar_view_model.dart';
import '../screens/splash/splash_view_model.dart';
import '../services/session_scheduler_service/session_socket.dart';

class AppConfig {
  // 서버 주소는 .env에서 읽는다. .env.example 참고
  static final String serverUrl = _url("SERVER_URL");
  static final String chatbotUrl = _url("CHATBOT_URL");
  static final String comfyuiUrl = _url("COMFYUI_URL");

  static String _url(String key) => (dotenv.maybeGet(key) ?? "").replaceAll(RegExp(r"/+$"), "");

  // 안내 문구를 보여주는 시간
  static const int stopScreenSec = 3;

  // 내 위치를 서버에 보내는 주기
  static const int locationSendPeriod = 10;

  // theme data
  static const Color primarySeedColor = Color(0xFF6750A4);
  static const Color secondarySeedColor = Color(0xFF3871BB);
  static const Color tertiarySeedColor = Color(0xFF6CA450);

  // global
  static const Color backgroundColor = Colors.white;
  static const Color mainColor = Color(0xff7038ff);

  // GetX 등록
  static void enrollGetxController() {
    // 로그인 관련 컨트롤러 ----------------------
    Get.put<SessionSocket>(SessionSocket(
      // 지도를 보고 있을 때만 내 위치를 서버에 알린다.
      currentLocation: () =>
          Get.find<MapViewModel>().navigationBarCurrentIndex.value == MapViewModel.mapIndex
              ? Get.find<GoogleMapViewModel>().currentPosition.value
              : null,
      onSharedPhoto: (photo) => Get.find<GoogleMapViewModel>().addSharedPhoto(photo),
    ));
    Get.put<RegisterViewModel>(RegisterViewModel());
    Get.put<SplashViewModel>(SplashViewModel());
    Get.put<LoginViewModel>(LoginViewModel());

    // 로그인 이후 사용될 컨트롤러 ----------------------
    Get.put<SelectionBarViewModel>(SelectionBarViewModel());
    Get.put<TagSelectionViewModel>(TagSelectionViewModel());
    Get.put<GoogleMapViewModel>(GoogleMapViewModel());
    Get.put<MapViewModel>(MapViewModel());
    Get.put<UploadViewModel>(UploadViewModel());
    Get.put<FolderViewModel>(FolderViewModel());
    Get.put<FolderSelectionViewModel>(FolderSelectionViewModel());
    Get.put<FolderInvitationViewModel>(FolderInvitationViewModel());

    // 사용자 정보 ----------------------
    Get.put<ProfileViewModel>(ProfileViewModel());
    Get.put<UserConfig>(UserConfig());

    // 챗봇
    Get.put<ChatbotViewModel>(ChatbotViewModel());
    // ComfyUI
    Get.put<ComfyuiViewModel>(ComfyuiViewModel());

    // 캘린더
    Get.put<CalendarViewModel>(CalendarViewModel());
  }
}
