import 'package:flutter/material.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 폴더의 표지. 가장 최근 사진을 보여주고, 사진이 없으면 폴더 모양을 보여준다.
class FolderCover extends StatelessWidget {
  const FolderCover({super.key, required this.folder, required this.size});

  final Folder folder;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cover = folder.latestPhotos.firstOrNull;
    return SizedBox.square(
      dimension: size,
      child: cover != null
          ? PhotoThumbnail(photoId: cover.photoId, borderRadius: PictoRadius.small)
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: PictoColors.primaryTint,
                borderRadius: PictoRadius.small,
              ),
              child: Icon(Icons.folder, size: size * 0.5, color: PictoColors.primary),
            ),
    );
  }
}
