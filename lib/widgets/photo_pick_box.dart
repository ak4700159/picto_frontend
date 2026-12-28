import 'package:flutter/material.dart';
import 'package:picto_frontend/theme.dart';

/// 갤러리에서 사진을 고르는 칸. 고르기 전에는 안내를, 고른 뒤에는 [photo]를 보여준다.
class PhotoPickBox extends StatelessWidget {
  const PhotoPickBox({
    super.key,
    required this.height,
    required this.title,
    required this.message,
    this.photo,
    required this.onPick,
    required this.onClear,
  });

  final double height;
  final String title;
  final String message;
  final Widget? photo;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return Material(
      color: PictoColors.surface,
      borderRadius: PictoRadius.large,
      clipBehavior: Clip.antiAlias,
      child: photo == null
          ? InkWell(
              onTap: onPick,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
                child: _PickGuide(title: title, message: message),
              ),
            )
          : SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  photo,
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      tooltip: "사진 빼기",
                      style: IconButton.styleFrom(
                        backgroundColor: _overlayColor,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onClear,
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 8,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        backgroundColor: _overlayColor,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        textStyle: Theme.of(context).textTheme.labelMedium,
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text("다른 사진"),
                      onPressed: onPick,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// 사진 위에 놓는 글자와 버튼의 배경. 밝은 사진에서도 흰 글자가 보인다.
final _overlayColor = PictoColors.ink.withValues(alpha: 0.6);

class _PickGuide extends StatelessWidget {
  const _PickGuide({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: PictoColors.primaryTint,
            child: Icon(Icons.add_photo_alternate_outlined, size: 28, color: PictoColors.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
