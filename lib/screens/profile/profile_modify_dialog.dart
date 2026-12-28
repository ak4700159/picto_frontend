import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/utils/get_widget.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';

import '../../config/app_config.dart';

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
  final _profileViewModel = Get.find<ProfileViewModel>();
  late final _accountController = TextEditingController(text: _profileViewModel.accountName.value);
  late final _introController = TextEditingController(text: _profileViewModel.intro.value);
  bool _sending = false;

  @override
  void dispose() {
    _accountController.dispose();
    _introController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    _sending = true;
    try {
      await _profileViewModel.modifyProfile(
        accountName: _accountController.text,
        intro: _introController.text,
      );
      if (mounted) Get.back();
      showMsgPopup(msg: "프로필을 수정했습니다.", space: 0.4);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "프로필을 수정하지 못했습니다."));
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: EdgeInsets.all(0),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        width: screen.width * 0.9,
        height: screen.height * 0.45,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _accountController,
                  style: _textStyle,
                  keyboardType: TextInputType.name,
                  decoration: getCustomInputDecoration(
                    label: "별칭 수정",
                    borderRadius: BorderRadius.circular(25),
                  ),
                  validator: accountValidator,
                ),
                SizedBox(height: screen.height * 0.01),
                TextFormField(
                  controller: _introController,
                  maxLines: 8,
                  style: _textStyle,
                  keyboardType: TextInputType.multiline,
                  decoration: getCustomInputDecoration(
                    label: "한줄 소개 수정",
                    borderRadius: BorderRadius.circular(25),
                  ),
                  validator: introValidator,
                ),
                Row(
                  children: [
                    _getButton(
                      text: "적용",
                      color: AppConfig.mainColor,
                      height: screen.height * 0.08,
                      onPressed: _submit,
                    ),
                    _getButton(
                      text: "취소",
                      color: Colors.red,
                      height: screen.height * 0.08,
                      onPressed: () => Get.back(),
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

  Widget _getButton({
    required String text,
    required Color color,
    required double height,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(8),
        child: FloatingActionButton(
          heroTag: null,
          onPressed: onPressed,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          backgroundColor: color,
          child: Text(text, style: _textStyle.copyWith(color: Colors.white)),
        ),
      ),
    );
  }

  static const _textStyle = TextStyle(
    fontSize: 12,
    fontFamily: "NotoSansKR",
    fontWeight: FontWeight.w600,
  );
}
