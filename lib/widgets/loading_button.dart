import 'package:flutter/material.dart';

/// 서버에 보내는 버튼. [loading]인 동안에는 돌아가는 표시를 보여주고 다시 누를 수 없다.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    this.loading = false,
    this.icon,
    this.color,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final IconData? icon;

  /// 버튼의 색. 정하지 않으면 메인 색
  final Color? color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: color == null ? null : FilledButton.styleFrom(backgroundColor: color),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                if (icon != null) Icon(icon, size: 20),
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}
