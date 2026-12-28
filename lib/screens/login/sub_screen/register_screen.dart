import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/login/password_field.dart';
import 'package:picto_frontend/screens/login/sub_screen/register_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';
import 'package:picto_frontend/widgets/loading_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _viewModel = Get.find<RegisterViewModel>();
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _passwordCheckController = TextEditingController();
  final _nameController = TextEditingController();
  final _accountController = TextEditingController();

  // 가입하기를 한 번 누른 뒤에는 고치는 대로 다시 검사해 오류 표시를 지운다.
  bool _submitted = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _passwordCheckController.dispose();
    _nameController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  void _signup() {
    setState(() => _submitted = true);
    final invalidFields = _formKey.currentState?.validateGranularly() ?? {};
    if (invalidFields.isNotEmpty) {
      // 인증코드 칸은 나중에 나타나 목록의 뒤에 있으므로, 화면에서 가장 위에 있는 칸을 찾는다.
      final topmost = invalidFields
          .map((field) => field.context)
          .reduce((a, b) => _topOf(a) <= _topOf(b) ? a : b);
      Scrollable.ensureVisible(
        topmost,
        alignment: 0.3,
        duration: const Duration(milliseconds: 300),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    _viewModel.signup(
      password: _passwordController.text,
      name: _nameController.text.trim(),
      accountName: _accountController.text.trim(),
    );
  }

  double _topOf(BuildContext field) =>
      (field.findRenderObject() as RenderBox).localToGlobal(Offset.zero).dy;

  void _confirmLeave() {
    showConfirmDialog(
      title: "가입을 그만둘까요?",
      message: "작성한 내용이 사라져요.",
      confirmText: "그만두기",
      destructive: true,
      onConfirm: () {
        _viewModel.reset();
        Get.offAllNamed('/login');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: GestureDetector(
        // 입력칸 밖을 누르면 키보드를 내린다.
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: AppBar(title: const Text("회원가입")),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 24),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _submitted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: Column(
                        spacing: 28,
                        children: [
                          const _EmailStep(),
                          const _EmailCodeStep(),
                          _PasswordStep(
                            password: _passwordController,
                            passwordCheck: _passwordCheckController,
                          ),
                          _NameStep(
                            name: _nameController,
                            account: _accountController,
                            onSubmitted: _signup,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Obx(
                      () => LoadingButton(
                        label: "가입하기",
                        loading: _viewModel.registerLoading.value,
                        onPressed: _signup,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 가입 순서의 한 단계. 끝낸 단계는 번호 대신 체크 표시를 보여준다.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.done,
    required this.children,
  });

  final int number;
  final String title;
  final bool done;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: done ? PictoColors.primary : PictoColors.primaryTint,
              child: done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                      "$number",
                      style: textTheme.labelMedium?.copyWith(
                        color: PictoColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            Expanded(child: Text(title, style: textTheme.titleMedium)),
            if (done)
              Text("완료", style: textTheme.labelMedium?.copyWith(color: PictoColors.primary)),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _EmailStep extends StatefulWidget {
  const _EmailStep();

  @override
  State<_EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends State<_EmailStep> {
  final _viewModel = Get.find<RegisterViewModel>();
  final _fieldKey = GlobalKey<FormFieldState<String>>();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _check() {
    if (!(_fieldKey.currentState?.validate() ?? false)) return;
    _focusNode.unfocus();
    _viewModel.checkEmail();
  }

  void _change() {
    _viewModel.changeEmail(_viewModel.email);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isAvailable = _viewModel.isEmailAvailable.value;
      final loading = _viewModel.emailCheckLoading.value;
      // 인증코드를 주고받는 동안 이메일이 바뀌면 다른 이메일의 결과가 남는다.
      final canChange =
          !_viewModel.emailCodeSendLoading.value && !_viewModel.emailCodeVerifyLoading.value;
      return _Step(
        number: 1,
        title: "이메일 확인",
        done: isAvailable,
        children: [
          _FieldWithButton(
            field: TextFormField(
              key: _fieldKey,
              focusNode: _focusNode,
              readOnly: isAvailable || loading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: "이메일",
                helperText: isAvailable ? "사용할 수 있는 이메일이에요." : "로그인할 때 쓰는 이메일이에요.",
                helperMaxLines: 2,
              ),
              validator: emailValidator,
              onChanged: _viewModel.changeEmail,
              onFieldSubmitted: (_) => _check(),
            ),
            button: isAvailable
                ? _StepButton(label: "바꾸기", onPressed: canChange ? _change : null)
                : _StepButton(label: "중복 확인", loading: loading, onPressed: _check),
          ),
        ],
      );
    });
  }
}

class _EmailCodeStep extends StatefulWidget {
  const _EmailCodeStep();

  @override
  State<_EmailCodeStep> createState() => _EmailCodeStepState();
}

class _EmailCodeStepState extends State<_EmailCodeStep> {
  final _viewModel = Get.find<RegisterViewModel>();
  final _fieldKey = GlobalKey<FormFieldState<String>>();

  void _verify() {
    final field = _fieldKey.currentState;
    if (field != null && field.validate()) _viewModel.verifyEmailCode(field.value ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final done = _viewModel.isEmailCodeAuth.value;
      final sending = _viewModel.emailCodeSendLoading.value;
      return _Step(
        number: 2,
        title: "인증코드",
        done: done,
        children: [
          if (done)
            const _StepText("이메일 인증을 마쳤어요.")
          else if (!_viewModel.isEmailAvailable.value)
            const _StepText("이메일을 확인하면 메일로 인증코드를 받을 수 있어요.")
          else if (!_viewModel.isEmailCodeSend.value)
            _StepButton(
              label: "인증코드 받기",
              loading: sending,
              onPressed: _viewModel.sendEmailCode,
            )
          else ...[
            _FieldWithButton(
              field: TextFormField(
                key: _fieldKey,
                autofocus: true,
                // 코드는 영문과 숫자로 되어 있다.
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: const InputDecoration(
                  labelText: "메일로 받은 인증코드",
                  helperText: "10분 안에 6자리를 입력해주세요.",
                  helperMaxLines: 2,
                ),
                validator: emailCodeValidator,
                onFieldSubmitted: (_) => _verify(),
              ),
              button: _StepButton(
                label: "확인",
                loading: _viewModel.emailCodeVerifyLoading.value,
                onPressed: _verify,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: sending ? null : _viewModel.sendEmailCode,
                child: Text(sending ? "보내는 중이에요" : "인증코드 다시 받기"),
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _PasswordStep extends StatelessWidget {
  const _PasswordStep({required this.password, required this.passwordCheck});

  final TextEditingController password;
  final TextEditingController passwordCheck;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([password, passwordCheck]),
      builder: (context, _) => _Step(
        number: 3,
        title: "비밀번호",
        done: newPasswdValidator(password.text) == null && password.text == passwordCheck.text,
        children: [
          PasswordField(
            controller: password,
            label: "비밀번호",
            helperText: "8자 이상 64자 이하로 정해주세요.",
            validator: newPasswdValidator,
          ),
          const SizedBox(height: 12),
          PasswordField(
            controller: passwordCheck,
            label: "비밀번호 다시 입력",
            validator: (value) => (value?.isEmpty ?? true)
                ? "비밀번호를 한 번 더 입력해주세요."
                : value == password.text
                    ? null
                    : "비밀번호가 일치하지 않습니다.",
          ),
        ],
      ),
    );
  }
}

class _NameStep extends StatelessWidget {
  const _NameStep({required this.name, required this.account, required this.onSubmitted});

  final TextEditingController name;
  final TextEditingController account;
  final VoidCallback onSubmitted;

  // 띄어쓰기만 적은 이름은 서버가 받지 않는다.
  static String? _validateName(String? value) => nameValidator(value?.trim());

  static String? _validateAccount(String? value) => accountValidator(value?.trim());

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([name, account]),
      builder: (context, _) => _Step(
        number: 4,
        title: "이름",
        done: _validateName(name.text) == null && _validateAccount(account.text) == null,
        children: [
          TextFormField(
            controller: name,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: "이름", helperText: "10자까지 쓸 수 있어요."),
            validator: _validateName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: account,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.nickname],
            decoration: const InputDecoration(
              labelText: "닉네임",
              helperText: "다른 사람에게 보여요. 10자까지 쓸 수 있어요.",
              helperMaxLines: 2,
            ),
            validator: _validateAccount,
            onFieldSubmitted: (_) => onSubmitted(),
          ),
        ],
      ),
    );
  }
}

/// 입력칸과 그 옆의 버튼. 버튼의 높이를 입력칸에 맞춘다.
class _FieldWithButton extends StatelessWidget {
  const _FieldWithButton({required this.field, required this.button});

  final Widget field;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(child: field),
        SizedBox(
          // 입력칸의 높이에는 아래의 안내 문구도 들어 있어, 라벨과 글 두 줄의 높이로 셈한다.
          height: 36 + MediaQuery.textScalerOf(context).scale(17) * 2,
          child: button,
        ),
      ],
    );
  }
}

/// 단계마다 서버에 확인하는 버튼. 채운 버튼은 맨 아래 "가입하기" 하나만 둔다.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, this.loading = false, required this.onPressed});

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(88, 52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        foregroundColor: PictoColors.primary,
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

class _StepText extends StatelessWidget {
  const _StepText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
    );
  }
}
