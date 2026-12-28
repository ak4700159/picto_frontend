import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/utils/popup.dart';

// 앱을 켜면 현재 위치를 찾고, 로그인한 적이 있으면 바로 지도로, 없으면 소개 화면으로 이동한다.
class SplashViewModel extends GetxController {
  final RxString statusMsg = "로딩중...".obs;

  @override
  void onReady() {
    super.onReady();
    _start();
  }

  Future<void> _start() async {
    await Get.find<GoogleMapViewModel>().startLocationTracking();
    await AuthSession().load();
    if (!AuthSession().isLoggedIn) {
      statusMsg.value = "안녕하세요! 처음 접속하시네요 반가워요!";
      await Future.delayed(const Duration(seconds: AppConfig.stopScreenSec));
      Get.offNamed('/guide');
      return;
    }

    statusMsg.value = "데이터 초기화 중 ... ";
    try {
      await Get.find<LoginViewModel>().enterApp();
    } catch (e) {
      // 로그인이 만료된 경우에는 이미 로그인 화면으로 이동했다.
      if (!AuthSession().isLoggedIn) return;
      Get.offNamed('/login');
      showErrorPopup(errorMessage(e, "내 정보를 불러오지 못했습니다. 다시 로그인해주세요."));
    }
  }
}
