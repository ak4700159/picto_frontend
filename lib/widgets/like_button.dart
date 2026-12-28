import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';

/// 사진 위에 놓는 좋아요 버튼. 누르면 바로 바뀌고, 서버가 받지 않으면 되돌린다.
class LikeButton extends StatefulWidget {
  const LikeButton({super.key, required this.photoId, required this.likes});

  final int photoId;
  final int likes;

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  late int _likes = widget.likes;
  bool _isLiked = false;
  bool _sending = false;

  // 서버에서 내가 좋아요를 눌렀는지와 최근 개수를 확인하는 일
  late Future<void> _checked;

  @override
  void initState() {
    super.initState();
    // 확인하지 못했으면 버튼을 누를 때 다시 확인한다.
    _checked = _check()..ignore();
  }

  Future<void> _check() async {
    final isLiked = await PhotoManagerApi().checkPhotoLike(photoId: widget.photoId);
    if (!mounted) return;
    setState(() => _isLiked = isLiked);
    // 개수를 받지 못하면 처음 받은 개수를 보여준다.
    final photo = await PhotoManagerApi()
        .getPhoto(photoId: widget.photoId)
        .onError<DioException>((_, __) => null);
    if (!mounted) return;
    setState(() => _likes = photo?.likes ?? _likes);
  }

  // 좋아요를 누르거나 취소한다.
  Future<void> _click() async {
    if (_sending) return;
    _sending = true;
    try {
      // 서버는 누를 때마다 반대로 바꾸므로, 지금 상태를 알아야 화면과 어긋나지 않는다.
      await _checked.onError<DioException>((_, __) => _checked = _check());
      if (!mounted) return;
      _toggle();
      try {
        await PhotoManagerApi().clickLike(photoId: widget.photoId);
      } on DioException {
        if (mounted) _toggle();
        rethrow;
      }
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "좋아요를 반영하지 못했습니다."));
    } finally {
      _sending = false;
    }
  }

  void _toggle() {
    setState(() {
      _isLiked = !_isLiked;
      _likes += _isLiked ? 1 : -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: _isLiked,
      label: "좋아요",
      child: Material(
        color: _isLiked ? PictoColors.primary : Colors.white24,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _click,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  Icon(
                    _isLiked ? Icons.favorite : Icons.favorite_outline,
                    size: 22,
                    color: Colors.white,
                  ),
                  Text(
                    '$_likes',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
