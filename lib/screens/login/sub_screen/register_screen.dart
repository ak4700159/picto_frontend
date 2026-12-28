import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/login/sub_screen/register_view_model.dart';
import 'package:picto_frontend/screens/map/top_box.dart';
import 'package:picto_frontend/utils/popup.dart';

import '../../../utils/get_widget.dart';
import '../../../utils/validator.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _registerController = Get.find<RegisterViewModel>();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        showConfirmDialog(
          title: "가입을 그만둘까요?",
          message: "작성한 내용이 사라집니다.",
          confirmText: "그만두기",
          destructive: true,
          onConfirm: () {
            _registerController.resetController();
            Get.offAllNamed('/login');
          },
        );
      },
      child: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus(); // 외부 터치 시 키보드 내림
        },
        child: Scaffold(
          body: SingleChildScrollView(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  children: [
                    TopBox(size: 0.1),
                    // 픽토 로고
                    Text('PICTO',
                        style: TextStyle(
                          fontSize: 28,
                          color: PictoColors.primary,
                          fontWeight: FontWeight.bold,
                        )),
                    Image.asset("assets/images/picto_logo.png",
                        colorBlendMode: BlendMode.modulate,
                        opacity: const AlwaysStoppedAnimation(0.4)),
                    TopBox(size: 0.07),
                    _getForm(context),
                    TopBox(size: 0.07),
                    Obx(() => _getRegisterButton(context)),
                    TopBox(size: 0.07),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _getForm(BuildContext context) {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width * 0.9,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _padding(
              child: TextFormField(
                style: _inputTextStyle,
                keyboardType: TextInputType.name,
                decoration: _getDecoration(label: "이름", hintText: "홍길동"),
                validator: nameValidator,
                onSaved: (value) => _registerController.name = value!,
              ),
            ),
            _padding(
              child: TextFormField(
                style: _inputTextStyle,
                keyboardType: TextInputType.name,
                decoration: _getDecoration(label: "계정명", hintText: "Hong"),
                validator: accountValidator,
                onSaved: (value) => _registerController.accountName = value!,
              ),
            ),
            Obx(() => _getEmailField()),
            // 이메일 중복 검사 이후 인증코드 전송 가능
            Obx(
              () => _registerController.isEmailAvailable.value
                  ? _getEmailAuthWidget(context)
                  : const SizedBox.shrink(),
            ),
            Obx(
              () => _getPasswordField(
                label: "비밀번호",
                onSaved: (value) => _registerController.passwd = value!,
              ),
            ),
            Obx(
              () => _getPasswordField(
                label: "비밀번호 재입력",
                onSaved: (value) => _registerController.passwdCheck = value!,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 이메일 입력칸 + 중복 검사 버튼
  Widget _getEmailField() {
    final isAvailable = _registerController.isEmailAvailable.value;
    return IntrinsicHeight(
      child: _padding(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: TextFormField(
                style: _inputTextStyle,
                keyboardType: TextInputType.emailAddress,
                decoration: _getDecoration(label: "이메일", hintText: "your@email.com"),
                validator: emailValidator,
                onChanged: _registerController.changeEmail,
                readOnly: isAvailable || _registerController.emailCheckLoading.value,
              ),
            ),
            Expanded(
              flex: 3,
              child: Container(
                margin: EdgeInsets.only(left: 8),
                decoration: _buttonDecoration,
                child: TextButton(
                  onPressed: isAvailable ? null : _registerController.validateEmail,
                  child: _registerController.emailCheckLoading.value
                      ? _getLoadingText("처리중")
                      : Text(isAvailable ? "사용 가능" : "중복 검사", style: _buttonTextStyle),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _getPasswordField({required String label, required FormFieldSetter<String> onSaved}) {
    final isHidden = _registerController.isPasswordVisible.value;
    return _padding(
      child: TextFormField(
        style: _inputTextStyle,
        obscureText: isHidden,
        decoration: _getDecoration(
          label: label,
          suffixIcon: IconButton(
            icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
            onPressed: _registerController.togglePasswordVisible,
          ),
        ),
        validator: newPasswdValidator,
        onSaved: onSaved,
      ),
    );
  }

  Widget _getRegisterButton(BuildContext context) {
    return Container(
      decoration: _buttonDecoration,
      width: MediaQuery.sizeOf(context).width * 0.7,
      height: MediaQuery.sizeOf(context).height * 0.06,
      padding: const EdgeInsets.all(2.0),
      child: _registerController.registerLoading.value
          ? Center(child: CircularProgressIndicator(color: Colors.white))
          : TextButton(
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                _formKey.currentState?.save();
                _registerController.signup();
              },
              child: Text("회원 가입", style: _buttonTextStyle.copyWith(fontSize: 16)),
            ),
    );
  }

  // 인증코드 입력칸 + 전송/확인 버튼
  Widget _getEmailAuthWidget(BuildContext context) {
    final isSent = _registerController.isEmailCodeSend.value;
    return IntrinsicHeight(
      child: _padding(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSent)
              Expanded(
                child: TextFormField(
                  style: _inputTextStyle,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _getDecoration(label: "인증코드", hintText: "XXXXXX"),
                  validator: emailCodeValidator,
                  onChanged: (value) => _registerController.emailCode = value,
                  readOnly: _registerController.isEmailCodeAuth.value,
                ),
              ),
            Expanded(
              child: Container(
                margin: EdgeInsets.only(left: 8),
                height: MediaQuery.sizeOf(context).height * 0.067,
                decoration: _buttonDecoration,
                child: _getEmailAuthButton(isSent),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _getEmailAuthButton(bool isSent) {
    if (_registerController.isEmailCodeAuth.value) {
      return Center(child: Text("이메일 인증 성공", style: _buttonTextStyle));
    }
    if (_registerController.emailCodeSendLoading.value) {
      return Center(child: _getLoadingText("인증 코드 전송 중"));
    }
    if (_registerController.emailCodeVerifyLoading.value) {
      return Center(child: _getLoadingText("인증 코드 확인 중"));
    }
    return TextButton(
      onPressed: isSent ? _registerController.verifyEmailCode : _registerController.sendEmailCode,
      child: Text(isSent ? "인증 코드 확인" : "인증 코드 전송", style: _buttonTextStyle),
    );
  }

  Widget _getLoadingText(String text) {
    return AnimatedTextKit(
      key: ValueKey(text),
      animatedTexts: [
        FadeAnimatedText(
          text,
          duration: Duration(seconds: 1),
          textStyle: _buttonTextStyle,
          textAlign: TextAlign.center,
        ),
      ],
      repeatForever: true,
    );
  }

  Widget _padding({required Widget child}) =>
      Padding(padding: const EdgeInsets.all(4.0), child: child);

  InputDecoration _getDecoration({required String label, String? hintText, Widget? suffixIcon}) {
    return getCustomInputDecoration(
      label: label,
      hintText: hintText,
      suffixIcon: suffixIcon,
      borderRadius: BorderRadius.circular(25),
    );
  }

  static const _inputTextStyle = TextStyle(
    fontSize: 12,
    fontFamily: "NotoSansKR",
    fontWeight: FontWeight.w600,
  );

  static const _buttonTextStyle = TextStyle(
    fontSize: 13,
    fontFamily: "NotoSansKR",
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  static final _buttonDecoration = BoxDecoration(
    borderRadius: BorderRadius.circular(25),
    color: PictoColors.primary,
  );
}
