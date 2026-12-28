import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/widgets/photo_image.dart';

import '../../services/photo_store_service/photo_store_api.dart';

class LatestLikePhotos extends StatefulWidget {
  const LatestLikePhotos({super.key});

  @override
  State<LatestLikePhotos> createState() => _LatestLikePhotosState();
}

class _LatestLikePhotosState extends State<LatestLikePhotos> {
  List<Photo> _photos = [];
  String _emptyMsg = "불러오는 중...";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var photos = <Photo>[];
    var emptyMsg = "좋아요 누른 사진이 없습니다.";
    try {
      photos = await PhotoManagerApi().getLikePhotos();
    } on DioException {
      emptyMsg = "좋아요 누른 사진을 불러오지 못했습니다.";
    }
    if (!mounted) return;
    setState(() {
      _photos = photos;
      _emptyMsg = emptyMsg;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            _emptyMsg,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: SizedBox(
        width: MediaQuery.sizeOf(context).width,
        height: MediaQuery.sizeOf(context).height * 0.25,
        child: GridView.builder(
          scrollDirection: Axis.horizontal,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1,
          ),
          itemCount: _photos.length,
          itemBuilder: (context, idx) => _LikePhotoTile(
            key: ValueKey(_photos[idx].photoId),
            photo: _photos[idx],
          ),
        ),
      ),
    );
  }
}

class _LikePhotoTile extends StatefulWidget {
  const _LikePhotoTile({super.key, required this.photo});

  final Photo photo;

  @override
  State<_LikePhotoTile> createState() => _LikePhotoTileState();
}

class _LikePhotoTileState extends State<_LikePhotoTile> {
  late final _imageData = PhotoStoreApi().downloadPhoto(photoId: widget.photo.photoId, scale: 0.3);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _imageData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        return Padding(
          padding: const EdgeInsets.all(4.0),
          child: GestureDetector(
            onTap: () => openPhoto(widget.photo),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: PhotoImage(imageData: snapshot.data),
            ),
          ),
        );
      },
    );
  }
}
