import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';

/// 서버의 사진 한 장. 화면에 나올 때 내려받으며, 받는 동안에는 연한 면을 보여준다.
/// 크기는 부모가 정한다. [placeholder]를 주면 사진이 없거나 받지 못했을 때 대신 보여준다.
class PhotoThumbnail extends StatefulWidget {
  const PhotoThumbnail({
    super.key,
    required this.photoId,
    this.size = PhotoSize.thumbnail,
    this.borderRadius = PictoRadius.medium,
    this.placeholder,
    this.onTap,
  });

  final int photoId;
  final PhotoSize size;
  final BorderRadius borderRadius;
  final Widget? placeholder;
  final VoidCallback? onTap;

  @override
  State<PhotoThumbnail> createState() => _PhotoThumbnailState();
}

class _PhotoThumbnailState extends State<PhotoThumbnail> {
  late Uint8List? _image = _cached;

  // 받아 둔 사진이면 깜빡이지 않고 바로 보여준다.
  late bool _loaded = _image != null;

  Uint8List? get _cached => PhotoStoreApi().cachedPhoto(photoId: widget.photoId, size: widget.size);

  @override
  void initState() {
    super.initState();
    if (!_loaded) _load();
  }

  @override
  void didUpdateWidget(PhotoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoId == widget.photoId && oldWidget.size == widget.size) return;
    _image = _cached;
    _loaded = _image != null;
    if (!_loaded) _load();
  }

  Future<void> _load() async {
    final photoId = widget.photoId;
    final image = await PhotoStoreApi().downloadPhoto(photoId: photoId, size: widget.size);
    if (!mounted || photoId != widget.photoId) return;
    setState(() {
      _image = image;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.placeholder ??
        const Center(child: Icon(Icons.image_not_supported_outlined, color: PictoColors.faint));
    return Material(
      color: PictoColors.surface,
      borderRadius: widget.borderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: switch (_image) {
            final image? => Ink.image(
                key: ValueKey(widget.photoId),
                image: MemoryImage(image),
                fit: BoxFit.cover,
                onImageError: (_, __) {},
                child: const SizedBox.expand(),
              ),
            null => _loaded ? fallback : const SizedBox.expand(),
          },
        ),
      ),
    );
  }
}
