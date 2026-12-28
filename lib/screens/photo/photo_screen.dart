import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';
import 'package:picto_frontend/utils/popup.dart';

import '../../models/photo.dart';
import '../../models/user.dart';
import '../../utils/functions.dart';
import '../../widgets/like_button.dart';

// 사진 상세 화면. openPhoto()로 연다.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final Photo photo = Get.arguments["photo"];
  final User user = Get.arguments["user"];
  late final _imageData =
      PhotoStoreApi().downloadPhoto(photoId: photo.photoId, size: PhotoSize.original);

  // 사진을 삭제하고 열려 있는 모든 화면에서 뺀다.
  Future<void> _deletePhoto() async {
    try {
      await PhotoStoreApi().deletePhoto(photo.photoId);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "사진을 삭제하지 못했습니다."));
      return;
    }
    Get.find<FolderViewModel>().removePhoto(photo.photoId);
    Get.find<GoogleMapViewModel>().removePhoto(photo.photoId);
    Get.find<CalendarViewModel>().removePhoto(photo.photoId);
    Get.find<ProfileViewModel>().removePhoto(photo.photoId);
    if (mounted) Get.back();
  }

  void _selectFolders() {
    Get.find<FolderSelectionViewModel>().selectedFolderIds.clear();
    Get.toNamed('/folder/select', arguments: {"photoId": photo.photoId});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 사진
          Positioned.fill(
            child: FutureBuilder(
                future: _imageData,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.data == null) {
                    return Center(
                      child: Text(
                        "사진을 불러오지 못했습니다.",
                        style: TextStyle(color: Colors.white70, fontFamily: "NotoSansKR"),
                      ),
                    );
                  }
                  return InteractiveViewer(
                    minScale: 0.1,
                    maxScale: 3.6,
                    child: Image.memory(
                      snapshot.data!,
                      fit: BoxFit.contain,
                    ),
                  );
                }),
          ),
          if (photo.userId == UserManagerApi().ownerId)
            Positioned(
                top: 20,
                right: 20,
                child: PopupMenuButton<void>(
                  color: Colors.white,
                  icon: const Icon(
                    Icons.more_vert,
                    color: PictoColors.primary,
                    size: 25,
                  ),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      onTap: _deletePhoto,
                      child: Row(
                        children: [
                          Icon(
                            Icons.folder_delete,
                            color: PictoColors.primary,
                          ),
                          const Text(
                            " 사진 삭제",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontFamily: "NotoSansKR",
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      onTap: _selectFolders,
                      child: Row(
                        children: [
                          Icon(
                            Icons.drive_file_move,
                            color: PictoColors.primary,
                          ),
                          Text(
                            " 사진 이동",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontFamily: "NotoSansKR",
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )),
          // 하단 정보 오버레이
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _getInfoWidget(context),
          ),
        ],
      ),
    );
  }

  Widget _getInfoWidget(BuildContext context) {
    return Container(
      width: MediaQuery.sizeOf(context).width,
      height: MediaQuery.sizeOf(context).height * 0.2,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.7),
          ],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 사진을 올린 사용자
          Expanded(
            flex: 1,
            child: UserAvatar(userId: user.userId, photoId: user.profilePhotoId),
          ),
          // 텍스트 정보
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Icon(
                        Icons.tag_sharp,
                        color: Colors.white70,
                        size: 15,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        '  ${photo.tag}',
                        style: TextStyle(
                          overflow: TextOverflow.ellipsis,
                          color: Colors.white70,
                          fontFamily: "NotoSansKR",
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Icon(
                        Icons.location_on,
                        color: Colors.white70,
                        size: 15,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        photo.userId == UserManagerApi().ownerId
                            ? '  ${photo.location}'
                            : '  ${photo.location.split(' ').take(3).join(' ')}',
                        style: TextStyle(
                          overflow: TextOverflow.visible,
                          color: Colors.white70,
                          fontFamily: "NotoSansKR",
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Icon(
                        Icons.date_range,
                        color: Colors.white70,
                        size: 15,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        '  ${formatDateKorean(photo.updateDatetime ?? 0)}',
                        style: TextStyle(
                          overflow: TextOverflow.ellipsis,
                          color: Colors.white70,
                          fontFamily: "NotoSansKR",
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 좋아요 하트
          Expanded(
            flex: 1,
            child: LikeButton(
              photoId: photo.photoId,
              likes: photo.likes,
            ),
          ),
        ],
      ),
    );
  }
}
