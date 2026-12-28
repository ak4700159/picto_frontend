import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';

class RegisterViewModel extends GetxController {
  String name = "";
  String accountName = "";
  String passwd = "";
  String passwdCheck = "";
  String emailCode = "";
  final RxString email = "".obs;
  final RxBool isPasswordVisible = true.obs;

  // 이메일 중복 검사 통과 여부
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

  void togglePasswordVisible() {
    isPasswordVisible.toggle();
  }

  // 이메일을 고치면 중복 검사와 인증을 다시 해야 한다.
  void changeEmail(String value) {
    email.value = value;
    emailCode = "";
    isEmailAvailable.value = false;
    isEmailCodeSend.value = false;
    isEmailCodeAuth.value = false;
  }

  Future<void> validateEmail() async {
    final invalid = emailValidator(email.value);
    if (invalid != null) {
      showMsgPopup(msg: invalid, space: 0.4);
      return;
    }
    await _request(emailCheckLoading, "이메일을 확인하지 못했습니다.", () async {
      await UserManagerApi().checkEmail(email.value);
      isEmailAvailable.value = true;
      showMsgPopup(msg: "사용 가능한 이메일입니다.", space: 0.4);
    });
  }

  Future<void> sendEmailCode() async {
    await _request(emailCodeSendLoading, "인증코드를 보내지 못했습니다.", () async {
      await UserManagerApi().sendEmailCode(email.value);
      isEmailCodeSend.value = true;
      showMsgPopup(msg: "인증코드를 전송하였습니다.", space: 0.4);
    });
  }

  Future<void> verifyEmailCode() async {
    final invalid = emailCodeValidator(emailCode);
    if (invalid != null) {
      showMsgPopup(msg: invalid, space: 0.4);
      return;
    }
    await _request(emailCodeVerifyLoading, "인증코드를 확인하지 못했습니다.", () async {
      final failure = await UserManagerApi().verifyEmailCode(email: email.value, code: emailCode);
      if (failure != null) {
        showErrorPopup(failure);
        return;
      }
      isEmailCodeAuth.value = true;
      showMsgPopup(msg: "인증코드 확인되었습니다!", space: 0.4);
    });
  }

  Future<void> signup() async {
    final notReady = _getNotReadyMessage();
    if (notReady != null) {
      showMsgPopup(msg: notReady, space: 0.4);
      return;
    }
    await _request(registerLoading, "회원 가입하지 못했습니다.", () async {
      final position = Get.find<GoogleMapViewModel>().positionOrDefault;
      await UserManagerApi().signup(
        email: email.value,
        password: passwd,
        name: name,
        accountName: accountName,
        lat: position.latitude,
        lng: position.longitude,
      );
      resetController();
      Get.offAllNamed('/login');
      showMsgPopup(msg: "회원 가입되었습니다. 로그인해주세요!", space: 0.4);
    });
  }

  String? _getNotReadyMessage() {
    if (!isEmailAvailable.value) return "이메일 중복 검사를 해주세요.";
    if (!isEmailCodeAuth.value) return "이메일 인증을 완료해주세요.";
    if (passwd != passwdCheck) return "비밀번호가 일치하지 않습니다.";
    return null;
  }

  // 서버에 요청하고, 실패하면 이유를 알린다.
  Future<void> _request(RxBool loading, String failureMsg, Future<void> Function() request) async {
    if (loading.value) return;
    loading.value = true;
    try {
      await request();
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, failureMsg));
    } finally {
      loading.value = false;
    }
  }

  void resetController() {
    name = "";
    accountName = "";
    passwd = "";
    passwdCheck = "";
    isPasswordVisible.value = true;
    changeEmail("");
  }
}
