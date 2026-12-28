import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 구역의 제목. 개수와 오른쪽 버튼을 함께 보여줄 수 있다.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.count,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 12),
  });

  final String title;
  final int? count;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  if (count != null)
                    TextSpan(text: '  $count', style: const TextStyle(color: PictoColors.primary)),
                ],
              ),
              style: textTheme.titleMedium,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
