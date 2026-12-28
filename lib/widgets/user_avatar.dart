import 'package:flutter/material.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 사용자의 대표 사진. 정하지 않았으면 사용자마다 다른 색의 사람 모양을 보여준다.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.userId,
    required this.photoId,
    this.size = 40,
    this.photoSize = PhotoSize.avatar,
    this.onTap,
  });

  final int userId;
  final int? photoId;
  final double size;
  final PhotoSize photoSize;
  final VoidCallback? onTap;

  static const _colors = [
    Color(0xff7038ff),
    Color(0xff2f80ed),
    Color(0xff0f9d8a),
    Color(0xffd9731a),
    Color(0xffc2378f),
    Color(0xff5b7a1e),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[userId % _colors.length];
    final person = ColoredBox(
      color: color.withValues(alpha: 0.14),
      child: Center(child: Icon(Icons.person, size: size * 0.6, color: color)),
    );
    final radius = BorderRadius.circular(size / 2);
    return SizedBox.square(
      dimension: size,
      child: photoId == null
          ? Material(
              color: PictoColors.surface,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: person),
            )
          : PhotoThumbnail(
              photoId: photoId!,
              size: photoSize,
              borderRadius: radius,
              placeholder: person,
              onTap: onTap,
            ),
    );
  }
}
