import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class RegisterViewModel extends GetxController {
  String email = "";
  // 확인을 마친 인증 코드. 가입할 때 함께 보낸다.
  String _code = "";

  // 이메일 중복 확인 통과 여부
  final RxBool isEmailAvailable = false.obs;
  // 인증 코드 전송 여부
  final RxBool isEmailCodeSend = false.obs;
  // 인증 코드 인증 완료 여부
  final RxBool isEmailCodeAuth = false.obs;

  // 서버의 응답을 기다리는 중
  final RxBool emailCheckLoading = false.obs;
  final RxBool emailCodeSendLoading = false.obs;
  final RxBool emailCodeVerifyLoading = false.obs;
  final RxBool registerLoading = false.obs;

  // 이메일을 고치면 중복 확인과 인증을 다시 해야 한다.
  void changeEmail(String value) {
    email = value;
    isEmailAvailable.value = false;
    isEmailCodeSend.value = false;
    isEmailCodeAuth.value = false;
  }

  Future<void> checkEmail() async {
    await _request(emailCheckLoading, "이메일을 확인하지 못했습니다.", (requested) async {
      await UserManagerApi().checkEmail(requested);
      if (email == requested) isEmailAvailable.value = true;
    });
  }

  Future<void> sendEmailCode() async {
    await _request(emailCodeSendLoading, "인증코드를 보내지 못했습니다.", (requested) async {
      await UserManagerApi().sendEmailCode(requested);
      if (email != requested) return;
      isEmailCodeSend.value = true;
      showMsgPopup("인증코드를 메일로 보냈습니다.");
    });
  }

  Future<void> verifyEmailCode(String code) async {
    await _request(emailCodeVerifyLoading, "인증코드를 확인하지 못했습니다.", (requested) async {
      final failure = await UserManagerApi().verifyEmailCode(email: requested, code: code);
      if (email != requested) return;
      if (failure != null) {
        showErrorPopup(failure);
        return;
      }
      _code = code;
      isEmailCodeAuth.value = true;
    });
  }

  Future<void> signup({
    required String password,
    required String name,
    required String accountName,
  }) async {
    if (!isEmailCodeAuth.value) {
      showErrorPopup(isEmailAvailable.value ? "이메일 인증을 먼저 완료해주세요." : "이메일 중복 확인을 먼저 해주세요.");
      return;
    }
    await _request(registerLoading, "회원가입하지 못했습니다.", (requested) async {
      final position = Get.find<GoogleMapViewModel>().positionOrDefault;
      await UserManagerApi().signup(
        email: requested,
        code: _code,
        password: password,
        name: name,
        accountName: accountName,
        lat: position.latitude,
        lng: position.longitude,
      );
      if (email != requested) return;
      reset();
      Get.offAllNamed('/login');
      showMsgPopup("회원가입했습니다. 로그인해주세요.");
    });
  }

  // 서버에 요청하고, 실패하면 이유를 알린다. [request]에는 요청할 때의 이메일을 넘긴다.
  // 기다리는 동안 가입을 그만두면 email이 비워지므로, 이메일이 달라졌으면 늦게 온 결과를 버린다.
  Future<void> _request(
    RxBool loading,
    String failureMsg,
    Future<void> Function(String email) request,
  ) async {
    if (loading.value) return;
    loading.value = true;
    final requested = email;
    try {
      await request(requested);
    } on DioException catch (e) {
      if (email == requested) showErrorPopup(errorMessage(e, failureMsg));
    } finally {
      loading.value = false;
    }
  }

  void reset() => changeEmail("");
}
