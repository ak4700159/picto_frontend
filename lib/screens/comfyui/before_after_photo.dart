import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/comfyui/edited_photo.dart';
import 'package:picto_frontend/theme.dart';

/// 편집 전후의 사진을 겹쳐 놓고, 좌우로 밀어 비교한다. 누르면 결과를 크게 본다.
class BeforeAfterPhoto extends StatefulWidget {
  const BeforeAfterPhoto({
    super.key,
    required this.before,
    required this.after,
    required this.height,
  });

  final Uint8List before;
  final Uint8List after;
  final double height;

  @override
  State<BeforeAfterPhoto> createState() => _BeforeAfterPhotoState();
}

class _BeforeAfterPhotoState extends State<BeforeAfterPhoto> with SingleTickerProviderStateMixin {
  // 편집 전 사진이 보이는 폭의 비율. 처음에는 전체를 보여주다가 절반까지 걷어 낸다.
  late final _split = AnimationController(vsync: this, value: 1)
    ..animateTo(0.5, duration: const Duration(milliseconds: 1500), curve: Curves.easeInOut);

  @override
  void dispose() {
    _split.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "편집 전후 비교",
      button: true,
      child: ClipRRect(
        borderRadius: PictoRadius.large,
        child: ColoredBox(
          color: PictoColors.surface,
          child: SizedBox(
            height: widget.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                Widget photo(Uint8List data) => SizedBox(
                      width: width,
                      height: widget.height,
                      child: EditedPhoto(data, maxSize: width),
                    );
                return GestureDetector(
                  onTap: () => Get.toNamed('/comfyui/photo', arguments: {"data": widget.after}),
                  onHorizontalDragUpdate: (details) => _split.value += details.delta.dx / width,
                  child: AnimatedBuilder(
                    animation: _split,
                    builder: (context, _) => Stack(
                      children: [
                        photo(widget.after),
                        ClipRect(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: _split.value,
                            child: ColoredBox(
                              color: PictoColors.surface,
                              child: photo(widget.before),
                            ),
                          ),
                        ),
                        Positioned(
                          left: width * _split.value - _SplitHandle.width / 2,
                          top: 0,
                          bottom: 0,
                          child: const _SplitHandle(),
                        ),
                        const Positioned(left: 12, top: 12, child: _PhotoLabel("전")),
                        const Positioned(right: 12, top: 12, child: _PhotoLabel("후")),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitHandle extends StatelessWidget {
  const _SplitHandle();

  static const double width = 36;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 2, color: Colors.white),
          const CircleAvatar(
            radius: width / 2,
            backgroundColor: Colors.white,
            child: Icon(Icons.compare_arrows, size: 20, color: PictoColors.ink),
          ),
        ],
      ),
    );
  }
}

class _PhotoLabel extends StatelessWidget {
  const _PhotoLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: PictoColors.ink.withValues(alpha: 0.6),
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
