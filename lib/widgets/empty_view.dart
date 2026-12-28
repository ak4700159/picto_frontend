import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 보여줄 내용이 없을 때. 무엇이 없는지와 다음에 할 수 있는 일을 알려준다.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: PictoColors.surface,
              child: Icon(icon, size: 30, color: PictoColors.faint),
            ),
            const SizedBox(height: 16),
            Text(title, style: textTheme.titleSmall, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(message!, style: textTheme.bodySmall, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
