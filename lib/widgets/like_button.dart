import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class LikeButton extends StatefulWidget {
  const LikeButton({super.key, required this.photoId, required this.likes});

  final int photoId;
  final int likes;

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  late int _likes = widget.likes;

  // 내가 좋아요를 눌렀는지. 서버에서 확인하기 전에는 null
  bool? _isLiked;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var isLiked = false;
    var likes = widget.likes;
    try {
      isLiked = await PhotoManagerApi().checkPhotoLike(photoId: widget.photoId);
      likes = (await PhotoManagerApi().getPhoto(photoId: widget.photoId))?.likes ?? likes;
    } on DioException {
      // 확인하지 못하면 처음 받은 개수를 보여준다.
    }
    if (!mounted) return;
    setState(() {
      _isLiked = isLiked;
      _likes = likes;
    });
  }

  // 좋아요를 누르거나 취소한다.
  Future<void> _click() async {
    if (_sending) return;
    _sending = true;
    try {
      await PhotoManagerApi().clickLike(photoId: widget.photoId);
      if (!mounted) return;
      setState(() {
        _isLiked = !_isLiked!;
        _likes += _isLiked! ? 1 : -1;
      });
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "좋아요를 반영하지 못했습니다."));
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (_isLiked == null) {
      return Center(
        child: SizedBox(
          height: width / 10,
          width: width / 10,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.grey,
          ),
        ),
      );
    }
    return SizedBox(
      height: width / 5,
      width: width / 5,
      child: Column(
        children: [
          IconButton(
            onPressed: _click,
            icon: Icon(
              _isLiked! ? Icons.favorite : Icons.favorite_border,
              color: _isLiked! ? AppConfig.mainColor : Colors.grey,
            ),
          ),
          Text(
            '$_likes',
            style: TextStyle(
              color: Colors.white,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
