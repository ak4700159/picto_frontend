import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/validator.dart';
import 'package:picto_frontend/widgets/loading_button.dart';

/// 화면을 옮겨도 안내 문구가 그대로 보이도록 앱 전체에서 하나만 쓴다. main.dart에서 등록한다.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// 잘 끝난 일을 화면 아래에 잠깐 알린다.
void showMsgPopup(String message) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2500),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// 로그인이 만료되었을 때 알리는 문구
const sessionExpiredMsg = "로그인이 만료되었습니다. 다시 로그인해주세요.";

/// 하지 못한 일과 그 이유를 알린다.
void showErrorPopup(String message) {
  // 로그인이 만료되면 기다리던 요청도 모두 실패한다. 만료 안내를 그 결과로 덮지 않는다.
  if (Get.routing.route?.settings.name == sessionExpiredMsg) return;
  _showPictoDialog(
    name: message,
    icon: Icons.priority_high_rounded,
    color: PictoColors.error,
    tint: PictoColors.errorTint,
    message: message,
    actions: [FilledButton(onPressed: Get.back, child: const Text("확인"))],
  );
}

/// 할지 말지 묻는다. 확인을 누르면 창을 닫은 뒤에 [onConfirm]을 부른다.
/// 지우거나 나가는 것처럼 되돌릴 수 없는 일이면 [destructive]를 켠다.
void showConfirmDialog({
  required String title,
  String? message,
  required String confirmText,
  bool destructive = false,
  required VoidCallback onConfirm,
}) {
  final color = destructive ? PictoColors.error : PictoColors.primary;
  _showPictoDialog(
    icon: destructive ? Icons.priority_high_rounded : Icons.question_mark_rounded,
    color: color,
    tint: destructive ? PictoColors.errorTint : PictoColors.primaryTint,
    title: title,
    message: message,
    actions: [
      OutlinedButton(onPressed: Get.back, child: const Text("취소")),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: color),
        onPressed: () {
          Get.back();
          onConfirm();
        },
        child: Text(confirmText),
      ),
    ],
  );
}

void _showPictoDialog({
  String? name,
  required IconData icon,
  required Color color,
  required Color tint,
  String? title,
  String? message,
  required List<Widget> actions,
}) {
  Get.dialog(name: name, Builder(builder: (context) {
    final textTheme = Theme.of(context).textTheme;
    return _DialogFrame(children: [
      CircleAvatar(
        radius: 24,
        backgroundColor: tint,
        child: Icon(icon, color: color, size: 24),
      ),
      const SizedBox(height: 16),
      if (title != null) Text(title, style: textTheme.titleMedium, textAlign: TextAlign.center),
      if (title != null && message != null) const SizedBox(height: 6),
      if (message != null)
        Text(
          message,
          style: title == null
              ? textTheme.bodyLarge
              : textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
          textAlign: TextAlign.center,
        ),
      const SizedBox(height: 24),
      _DialogActions(actions),
    ]);
  }));
}

/// 비밀번호를 다시 정할 수 있는 링크를 메일로 받는 창
void showPasswordResetMailPopup() {
  Get.dialog(
    barrierDismissible: false,
    _InputPopup(
      title: "비밀번호 재설정",
      description: "가입한 이메일로 비밀번호를 다시 정할 수 있는 링크를 보내드려요.",
      fields: const [
        _InputField(
          label: "이메일",
          validator: emailValidator,
          keyboardType: TextInputType.emailAddress,
        ),
      ],
      submitText: "보내기",
      onSubmit: (values) => UserManagerApi().sendPasswordReset(values[0]),
      // 서버는 가입한 이메일인지 알려 주지 않는다.
      successMsg: "가입한 이메일이면 비밀번호 재설정 메일이 도착합니다. 메일함을 확인해주세요.",
      failureMsg: "메일을 보내지 못했습니다.",
    ),
  );
}

/// 비밀번호를 바꾸는 창
void showPasswordChangePopup() {
  Get.dialog(
    barrierDismissible: false,
    _InputPopup(
      title: "비밀번호 변경",
      fields: const [
        _InputField(label: "지금 비밀번호", validator: passwdValidator, obscureText: true),
        _InputField(label: "새 비밀번호", validator: newPasswdValidator, obscureText: true),
      ],
      submitText: "변경",
      onSubmit: (values) =>
          UserManagerApi().changePassword(oldPassword: values[0], newPassword: values[1]),
      successMsg: "비밀번호를 변경했습니다.",
      failureMsg: "비밀번호를 변경하지 못했습니다.",
    ),
  );
}

/// 비밀번호를 확인하고 계정을 삭제하는 창
void showWithdrawPopup({required VoidCallback onDeleted}) {
  Get.dialog(
    barrierDismissible: false,
    _InputPopup(
      title: "계정 삭제",
      description: "올린 사진과 폴더도 모두 사라지며 되돌릴 수 없어요.",
      fields: const [
        _InputField(label: "비밀번호 확인", validator: passwdValidator, obscureText: true),
      ],
      submitText: "삭제",
      destructive: true,
      onSubmit: (values) => UserManagerApi().withdraw(password: values[0]),
      onSuccess: onDeleted,
      successMsg: "계정이 삭제되었습니다.",
      failureMsg: "계정을 삭제하지 못했습니다.",
    ),
  );
}

class _InputField {
  const _InputField({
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

// 값을 입력받아 서버에 보내고 결과를 알려 주는 창
class _InputPopup extends StatefulWidget {
  const _InputPopup({
    required this.title,
    this.description,
    required this.fields,
    required this.submitText,
    this.destructive = false,
    required this.onSubmit,
    this.onSuccess,
    required this.successMsg,
    required this.failureMsg,
  });

  final String title;
  final String? description;
  final List<_InputField> fields;
  final String submitText;
  final bool destructive;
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
      if (mounted) closeScreen(context);
      widget.onSuccess?.call();
      showMsgPopup(widget.successMsg);
    } on DioException catch (e) {
      if (mounted) setState(() => _sending = false);
      showErrorPopup(errorMessage(e, widget.failureMsg));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      // 기다리는 동안 닫고 계정을 바꾸면 다른 계정에 결과가 반영되므로, 끝날 때까지 닫지 못하게 한다.
      canPop: !_sending,
      child: _DialogFrame(children: [
        Text(widget.title, style: textTheme.titleMedium, textAlign: TextAlign.center),
        if (widget.description != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.description!,
            style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 20),
        for (final (i, field) in widget.fields.indexed) ...[
          TextFormField(
            controller: _controllers[i],
            autofocus: i == 0,
            keyboardType: field.keyboardType,
            obscureText: field.obscureText,
            textInputAction:
                i == widget.fields.length - 1 ? TextInputAction.done : TextInputAction.next,
            onFieldSubmitted: i == widget.fields.length - 1 ? (_) => _submit() : null,
            decoration: InputDecoration(labelText: field.label),
            validator: field.validator,
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),
        _DialogActions([
          OutlinedButton(onPressed: _sending ? null : Get.back, child: const Text("취소")),
          LoadingButton(
            label: widget.submitText,
            loading: _sending,
            color: widget.destructive ? PictoColors.error : null,
            onPressed: _submit,
          ),
        ]),
      ]),
    );
  }
}

// 안내 창의 공통 모양
class _DialogFrame extends StatelessWidget {
  const _DialogFrame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _DialogActions extends StatelessWidget {
  const _DialogActions(this.buttons);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [for (final button in buttons) Expanded(child: button)],
    );
  }
}

/// 픽토리가 써 준 글처럼 긴 안내를 보여준다. 빈 줄 다음에 오는 첫 줄은 소제목으로 굵게 보여준다.
void showGuidePopup(String text) {
  final lines = text.trim().split('\n').map((line) => line.trim()).toList();
  showPictoSheet(
    title: "촬영 가이드",
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, line) in lines.indexed)
              if (line.isEmpty)
                const SizedBox(height: 14)
              else
                Text(
                  line,
                  style: i == 0 || lines[i - 1].isEmpty
                      ? textTheme.titleSmall?.copyWith(height: 1.8)
                      : textTheme.bodyMedium,
                ),
          ],
        ),
      );
    },
  );
}

/// 아래에서 올라오는 창. 내용이 길면 [builder]가 스크롤되는 위젯을 돌려준다.
/// 화면 높이의 [maxHeight]배까지 커지며, [expand]를 켜면 처음부터 그 높이로 연다.
Future<void> showPictoSheet({
  String? title,
  double maxHeight = 0.85,
  bool expand = false,
  required WidgetBuilder builder,
}) {
  return Get.bottomSheet<void>(
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: PictoRadius.sheet),
    clipBehavior: Clip.antiAlias,
    Builder(builder: (context) {
      final height = MediaQuery.sizeOf(context).height * maxHeight;
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height, minHeight: expand ? height : 0),
          child: Column(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 끌어내려서 닫을 수 있다는 표시
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 14),
                  width: 40,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: PictoColors.line,
                    borderRadius: PictoRadius.small,
                  ),
                ),
              ),
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 14),
                  child: Text(title, style: Theme.of(context).textTheme.titleLarge),
                ),
              Flexible(child: builder(context)),
            ],
          ),
        ),
      );
    }),
  );
}
