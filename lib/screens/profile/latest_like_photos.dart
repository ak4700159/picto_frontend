import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';
import 'package:picto_frontend/widgets/section_title.dart';

/// 좋아요 누른 사진. 최근에 누른 사진부터 옆으로 넘기며 본다.
class LatestLikePhotos extends StatefulWidget {
  const LatestLikePhotos({super.key});

  @override
  State<LatestLikePhotos> createState() => _LatestLikePhotosState();
}

class _LatestLikePhotosState extends State<LatestLikePhotos> {
  // 아직 받지 못했으면 null
  List<Photo>? _photos;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Photo>? photos;
    try {
      photos = await PhotoManagerApi().getLikePhotos();
    } on DioException {
      // 이미 받은 목록이 있으면 그대로 보여준다.
    }
    if (!mounted) return;
    setState(() {
      _failed = photos == null;
      _photos = photos ?? _photos;
    });
  }

  void _retry() {
    setState(() => _failed = false);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle("좋아요 누른 사진", count: photos?.length),
        if (photos == null && _failed)
          EmptyView(
            icon: Icons.cloud_off_outlined,
            title: "좋아요 누른 사진을 불러오지 못했어요",
            action: OutlinedButton(onPressed: _retry, child: const Text("다시 시도")),
          )
        else if (photos == null)
          const LoadingView()
        else if (photos.isEmpty)
          const EmptyView(
            icon: Icons.favorite_outline,
            title: "아직 좋아요 누른 사진이 없어요",
            message: "마음에 드는 사진에 좋아요를 누르면 여기에 모여요.",
          )
        else
          // 사진을 보면서 좋아요를 취소했을 수 있으므로 돌아오면 다시 받는다.
          _PhotoStrip(photos: photos, onPhotoClosed: _load),
      ],
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos, required this.onPhotoClosed});

  final List<Photo> photos;
  final VoidCallback onPhotoClosed;

  static const double _tileSize = 108;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final rowCount = photos.length > 3 ? 2 : 1;
    return SizedBox(
      height: _tileSize * rowCount + _gap * (rowCount - 1),
      child: GridView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: pagePadding),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: rowCount,
          mainAxisSpacing: _gap,
          crossAxisSpacing: _gap,
        ),
        itemCount: photos.length,
        itemBuilder: (context, index) {
          final photo = photos[index];
          return Semantics(
            key: ValueKey(photo.photoId),
            button: true,
            label: photo.location,
            child: PhotoThumbnail(
              photoId: photo.photoId,
              onTap: () => openPhoto(photo, onClosed: onPhotoClosed),
            ),
          );
        },
      ),
    );
  }
}
