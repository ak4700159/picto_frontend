import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/screens/login/password_field.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/picto_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _viewModel = Get.find<LoginViewModel>();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    _viewModel.login(email: _emailController.text, password: _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final subText = Theme.of(context).textTheme.bodyMedium?.copyWith(color: PictoColors.subInk);
    return GestureDetector(
      // 입력칸 밖을 누르면 키보드를 내린다.
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(pagePadding),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const PictoLogo(scale: 1.5, fontSize: 30),
                      const SizedBox(height: 4),
                      Text("지도 위에 사진을 기록하고 함께 나눠요", style: subText, textAlign: TextAlign.center),
                      const SizedBox(height: 36),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: "이메일"),
                        validator: emailValidator,
                      ),
                      const SizedBox(height: 12),
                      PasswordField(
                        controller: _passwordController,
                        label: "비밀번호",
                        autofillHint: AutofillHints.password,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _login,
                        validator: passwdValidator,
                      ),
                      const SizedBox(height: 20),
                      Obx(
                        () => LoadingButton(
                          label: "로그인",
                          loading: _viewModel.loading.value,
                          onPressed: _login,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: PictoColors.subInk,
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: showPasswordResetMailPopup,
                          child: const Text("비밀번호 재설정"),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text("PICTO가 처음이신가요?", style: subText, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Get.toNamed('/register'),
                        child: const Text("회원가입"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
