import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/validator.dart';

import '../config/app_config.dart';
import 'get_widget.dart';

void showErrorPopup(String errorMsg) {
  Get.dialog(
    barrierDismissible: true,
    AlertDialog(
      contentPadding: EdgeInsets.all(10),
      backgroundColor: Colors.white,
      content: SingleChildScrollView(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              flex: 1,
              child: Icon(
                Icons.info,
                size: 30,
                color: Colors.red,
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Text(
                  convertNaturalKorean(errorMsg),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.red,
                    fontFamily: "NotoSansKR",
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void showMsgPopup({required String msg, required double space}) {
  Get.dialog(
    barrierColor: Colors.transparent,
    GestureDetector(
      onTap: () {
        Get.back();
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(50),
        child: Builder(
          builder: (BuildContext context) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 0.5,
                          spreadRadius: 0.5,
                          color: Colors.grey.shade400,
                          offset: Offset(0, 5),
                        )
                      ],
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Expanded(
                          flex: 1,
                          child: Icon(
                            Icons.info,
                            size: 30,
                            color: AppConfig.mainColor,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              convertNaturalKorean(msg),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black,
                                fontFamily: "NotoSansKR",
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * space,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// 예/아니요를 묻는 창. "아니요"를 누르면 창만 닫힌다.
void showSelectionDialog({
  required BuildContext context,
  required String content,
  required VoidCallback positiveEvent,
}) {
  double width = MediaQuery.sizeOf(context).width;
  double height = MediaQuery.sizeOf(context).height;
  Get.dialog(
    Dialog(
      insetPadding: EdgeInsets.all(0),
      child: Container(
        width: width * 0.8,
        height: height * 0.16,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Text(
                  content,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black,
                    fontFamily: "NotoSansKR",
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(
                height: height * 0.01,
              ),
              SizedBox(
                width: width * 0.7,
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.black, width: 1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            backgroundColor: AppConfig.mainColor,
                          ),
                          onPressed: positiveEvent,
                          child: Text(
                            "네",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontFamily: "NotoSansKR",
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.black, width: 1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            backgroundColor: Colors.white,
                          ),
                          onPressed: () => Get.back(),
                          child: Text(
                            "아니요",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black,
                              fontFamily: "NotoSansKR",
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 비밀번호를 다시 정할 수 있는 링크를 메일로 받는 창
void showPasswordResetMailPopup() {
  _showInputPopup(
    fields: [
      _InputField(
          label: "계정 이메일", validator: emailValidator, keyboardType: TextInputType.emailAddress),
    ],
    submitText: "재설정 메일 보내기",
    onSubmit: (values) => UserManagerApi().sendPasswordReset(values[0]),
    successMsg: "비밀번호를 다시 정할 수 있는 링크를 이메일로 보냈습니다.",
    failureMsg: "메일을 보내지 못했습니다.",
  );
}

/// 비밀번호를 바꾸는 창
void showPasswordChangePopup() {
  _showInputPopup(
    fields: [
      _InputField(label: "사용중인 비밀번호", validator: passwdValidator, obscureText: true),
      _InputField(label: "새로운 비밀번호 작성", validator: newPasswdValidator, obscureText: true),
    ],
    submitText: "비밀번호 적용",
    onSubmit: (values) =>
        UserManagerApi().changePassword(oldPassword: values[0], newPassword: values[1]),
    successMsg: "비밀번호 변경에 성공하였습니다!",
    failureMsg: "비밀번호를 변경하지 못했습니다.",
  );
}

/// 비밀번호를 확인하고 계정을 삭제하는 창
void showWithdrawPopup({required VoidCallback onDeleted}) {
  _showInputPopup(
    description: "계정을 삭제하면 올린 사진과 폴더도 모두 사라지며 되돌릴 수 없습니다.",
    fields: [
      _InputField(label: "비밀번호 확인", validator: passwdValidator, obscureText: true),
    ],
    submitText: "계정 삭제",
    onSubmit: (values) => UserManagerApi().withdraw(password: values[0]),
    onSuccess: onDeleted,
    successMsg: "계정이 삭제되었습니다.",
    failureMsg: "계정을 삭제하지 못했습니다.",
  );
}

class _InputField {
  _InputField({
    required this.label,
    required this.validator,
    this.keyboardType,
    this.obscureText = false,
  });

  final String label;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final bool obscureText;
}

void _showInputPopup({
  String? description,
  required List<_InputField> fields,
  required String submitText,
  required Future<void> Function(List<String> values) onSubmit,
  VoidCallback? onSuccess,
  required String successMsg,
  required String failureMsg,
}) {
  Get.dialog(
    barrierDismissible: false,
    _InputPopup(
      description: description,
      fields: fields,
      submitText: submitText,
      onSubmit: onSubmit,
      onSuccess: onSuccess,
      successMsg: successMsg,
      failureMsg: failureMsg,
    ),
  );
}

// 값을 입력받아 서버에 보내고 결과를 알려 주는 창
class _InputPopup extends StatefulWidget {
  const _InputPopup({
    required this.description,
    required this.fields,
    required this.submitText,
    required this.onSubmit,
    required this.onSuccess,
    required this.successMsg,
    required this.failureMsg,
  });

  final String? description;
  final List<_InputField> fields;
  final String submitText;
  final Future<void> Function(List<String> values) onSubmit;

  // 창을 닫은 뒤에 할 일
  final VoidCallback? onSuccess;
  final String successMsg;
  final String failureMsg;

  @override
  State<_InputPopup> createState() => _InputPopupState();
}

class _InputPopupState extends State<_InputPopup> {
  final _formKey = GlobalKey<FormState>();
  late final _controllers = [for (final _ in widget.fields) TextEditingController()];
  bool _sending = false;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    try {
      await widget.onSubmit([for (final controller in _controllers) controller.text]);
      if (mounted) Get.back();
      widget.onSuccess?.call();
      showMsgPopup(msg: widget.successMsg, space: 0.4);
    } on DioException catch (e) {
      if (mounted) setState(() => _sending = false);
      showErrorPopup(errorMessage(e, widget.failureMsg));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: EdgeInsets.all(0),
      child: Container(
        padding: EdgeInsets.all(8),
        width: screen.width * 0.9,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.description != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(widget.description!, style: _textStyle(Colors.black)),
                  ),
                for (int i = 0; i < widget.fields.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(5.0),
                    child: TextFormField(
                      controller: _controllers[i],
                      keyboardType: widget.fields[i].keyboardType,
                      obscureText: widget.fields[i].obscureText,
                      style: _textStyle(Colors.black),
                      decoration: getCustomInputDecoration(
                        label: widget.fields[i].label,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      validator: widget.fields[i].validator,
                    ),
                  ),
                Row(
                  children: [
                    _button(
                      height: screen.height * 0.06,
                      color: AppConfig.mainColor,
                      onPressed: _submit,
                      child: _sending
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 1),
                            )
                          : Text(widget.submitText, style: _textStyle(Colors.white)),
                    ),
                    _button(
                      height: screen.height * 0.06,
                      color: Colors.red,
                      onPressed: () => Get.back(),
                      child: Text("취소", style: _textStyle(Colors.white)),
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

  TextStyle _textStyle(Color color) => TextStyle(
        fontSize: 12,
        fontFamily: "NotoSansKR",
        fontWeight: FontWeight.w600,
        color: color,
      );

  Widget _button({
    required double height,
    required Color color,
    required VoidCallback onPressed,
    required Widget child,
  }) {
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.all(8),
        child: FloatingActionButton(
          heroTag: null,
          onPressed: onPressed,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          backgroundColor: color,
          child: child,
        ),
      ),
    );
  }
}

void showGuidePopup(String msg) {
  final List<String> lines = msg.split('\n');
  final List<InlineSpan> spans = [];

  bool nextLineBold = false;

  for (int i = 0; i < lines.length; i++) {
    final currentLine = lines[i].trim();

    // 이전 줄과 현재 줄이 모두 비어있으면 다음 줄을 강조 대상으로 지정
    if (i > 0 && lines[i - 1].trim().isEmpty && currentLine.isNotEmpty || i == 0) {
      nextLineBold = true;
    }

    // 줄 스타일 결정
    final TextStyle style = TextStyle(
      fontSize: nextLineBold
          ? lines.length - 1 == i
              ? 13
              : 14
          : 12,
      fontWeight: nextLineBold ? FontWeight.w500 : FontWeight.w300,
      color: Colors.black,
      fontFamily: "NotoSansKR",
    );

    String addNull = lines.length - 1 == i ? "" : "\n";
    spans.add(TextSpan(text: currentLine + addNull, style: style));

    // 강조는 단 한 줄만, 이후에는 false로 초기화
    nextLineBold = false;
  }

  Get.dialog(
    AlertDialog(
      titlePadding: EdgeInsets.all(10),
      contentPadding: EdgeInsets.only(
        bottom: 25,
        left: 18,
        right: 18,
      ),
      backgroundColor: Colors.white,
      title: Container(
        decoration: BoxDecoration(
            border: Border(
          bottom: BorderSide(
            width: 1,
            color: Colors.grey,
          ),
        )),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Icon(Icons.bookmark),
            const Text(
              '가이드라인',
              style: TextStyle(
                color: AppConfig.mainColor,
                fontFamily: "NotoSansKR",
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
                padding: EdgeInsets.all(0),
                onPressed: () => Get.back(),
                icon: Icon(Icons.cancel_outlined)),
          ],
        ),
      ),
      content: SingleChildScrollView(
        child: RichText(
          text: TextSpan(children: spans),
          textAlign: TextAlign.start,
        ),
      ),
    ),
  );
}
