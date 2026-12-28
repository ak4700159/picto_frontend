import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';
import 'package:picto_frontend/widgets/loading_button.dart';

/// 닉네임, 소개, 공개 여부를 바꾸는 창
void showProfileModifyDialog() {
  Get.dialog(barrierDismissible: false, const _ProfileModifyDialog());
}

class _ProfileModifyDialog extends StatefulWidget {
  const _ProfileModifyDialog();

  @override
  State<_ProfileModifyDialog> createState() => _ProfileModifyDialogState();
}

class _ProfileModifyDialogState extends State<_ProfileModifyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _viewModel = Get.find<ProfileViewModel>();
  late final _accountController = TextEditingController(text: _viewModel.accountName.value);
  late final _introController = TextEditingController(text: _viewModel.intro.value);
  late bool _profileActive = _viewModel.profileActive.value;
  bool _sending = false;

  @override
  void dispose() {
    _accountController.dispose();
    _introController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    final isCurrent = AuthSession().watchLogin();
    try {
      await _viewModel.modifyProfile(
        accountName: _accountController.text.trim(),
        intro: _introController.text.trim(),
        profileActive: _profileActive,
      );
      if (mounted) closeScreen(context);
      if (isCurrent()) showMsgPopup("프로필을 수정했습니다.");
    } on DioException catch (e) {
      if (mounted) setState(() => _sending = false);
      if (isCurrent()) showErrorPopup(errorMessage(e, "프로필을 수정하지 못했습니다."));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("프로필 수정", style: textTheme.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _accountController,
                  maxLength: 10,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: "닉네임"),
                  // 띄어쓰기만 적은 닉네임은 서버가 받지 않는다.
                  validator: (value) => accountValidator(value?.trim()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _introController,
                  maxLength: 100,
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    labelText: "소개",
                    hintText: "나를 소개하는 말을 적어 보세요",
                    alignLabelWithHint: true,
                  ),
                  validator: introValidator,
                ),
                const SizedBox(height: 8),
                _ProfileActiveSwitch(
                  value: _profileActive,
                  onChanged: (value) => setState(() => _profileActive = value),
                ),
                const SizedBox(height: 24),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _sending ? null : Get.back,
                        child: const Text("취소"),
                      ),
                    ),
                    Expanded(
                      child: LoadingButton(label: "저장", loading: _sending, onPressed: _submit),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileActiveSwitch extends StatelessWidget {
  const _ProfileActiveSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PictoColors.surface,
      borderRadius: PictoRadius.medium,
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
        title: const Text("프로필 공개"),
        subtitle: Text(value ? "다른 사람도 내 이름과 소개를 볼 수 있어요" : "이름과 소개는 나에게만 보여요"),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
