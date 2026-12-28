import 'package:flutter/material.dart';

/// 비밀번호 입력칸. 오른쪽 버튼으로 입력한 글자를 볼 수 있다.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helperText,
    this.autofillHint = AutofillHints.newPassword,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final String autofillHint;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final FormFieldValidator<String> validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = widget.onSubmitted;
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      autofillHints: [widget.autofillHint],
      textInputAction: widget.textInputAction,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        // 키보드의 "다음"을 누르면 이 버튼이 아니라 다음 입력칸으로 가야 한다.
        suffixIcon: ExcludeFocusTraversal(
          child: IconButton(
            tooltip: _hidden ? "비밀번호 보기" : "비밀번호 숨기기",
            icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      ),
      validator: widget.validator,
    );
  }
}
