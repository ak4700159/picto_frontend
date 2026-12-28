import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';

class Folder {
  final int generatorId;
  final int folderId;
  final String name;
  final String? content;
  final int sharedDatetime;

  // 공유 중인 사용자
  List<User> users = [];

  // 공유된 사진과 그 사진의 마커
  List<Photo> photos = [];
  List<PictoMarker> markers = [];

  Folder({
    required this.folderId,
    required this.name,
    required this.generatorId,
    required this.sharedDatetime,
    this.content,
  });

  factory Folder.fromJson(Map<String, dynamic> json) {
    return Folder(
      folderId: json["folderId"],
      name: json["folderName"],
      generatorId: json["generatorId"] ?? json["userId"],
      sharedDatetime: json["sharedDatetime"],
      content: json["content"],
    );
  }

  // 가입할 때 생기는 기본 폴더. 내가 올린 사진이 모두 들어 있고, 공유하거나 지울 수 없다.
  bool get isDefault => name == "default";

  // 화면에 보여줄 이름
  String get displayName => isDefault ? "내 사진" : name;

  // 나 말고도 참여한 사람이 있는 폴더
  bool get isShared => !isDefault && users.length > 1;

  /// 사용자와 사진을 서버와 맞춘다. 받지 못한 항목은 이전 내용을 그대로 두고 false를 돌려준다.
  Future<bool> update() async {
    final results = await Future.wait([
      _succeeds(_updateUsers),
      _succeeds(_updatePhotos),
    ]);
    return !results.contains(false);
  }

  Future<bool> _succeeds(Future<void> Function() task) async {
    try {
      await task();
      return true;
    } on DioException {
      return false;
    }
  }

  Future<void> _updateUsers() async {
    users = isDefault
        ? [Get.find<ProfileViewModel>().toUser()]
        : await FolderManagerApi().getUsersInFolder(folderId: folderId);
  }

  Future<void> _updatePhotos() async {
    photos = await FolderManagerApi().getPhotosInFolder(folderId: folderId);
    // 지도에 그린 그림을 다시 쓰기 위해 같은 사진의 마커는 그대로 둔다.
    final previous = {for (final marker in markers) marker.photo.photoId: marker};
    markers = photos.map((photo) {
      final marker = previous[photo.photoId];
      if (marker != null) return marker..photo = photo;
      return PictoMarker(
        photo: photo,
        type: photo.userId == UserManagerApi().ownerId
            ? PictoMarkerType.userPhoto
            : PictoMarkerType.folderPhoto,
      );
    }).toList();
  }

  // 최근에 올린 사진부터
  List<Photo> get latestPhotos =>
      [...photos]..sort((a, b) => (b.updateDatetime ?? 0).compareTo(a.updateDatetime ?? 0));

  void removePhoto(int photoId) {
    photos.removeWhere((photo) => photo.photoId == photoId);
    markers.removeWhere((marker) => marker.photo.photoId == photoId);
  }

  // 폴더에서 나간 사용자이면 null
  User? getUser(int userId) => users.firstWhereOrNull((user) => user.userId == userId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Folder && folderId == other.folderId);

  @override
  int get hashCode => folderId.hashCode;
}
