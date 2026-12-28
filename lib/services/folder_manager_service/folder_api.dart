import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/models/notice.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';

/// 폴더 서버. 실패하면 DioException을 던지므로 "실패"와 "0개"를 구분할 수 있다.
class FolderManagerApi {
  FolderManagerApi._();

  static final FolderManagerApi _handler = FolderManagerApi._();

  factory FolderManagerApi() => _handler;

  final _dio = createPictoDio();
  static const _path = "/folder-manager/folders";

  int? get _userId => AuthSession().ownerId;

  // 폴더 생성
  Future<Folder> createFolder({required String folderName, required String content}) async {
    final response = await _dio.post(
      _path,
      data: {"generatorId": _userId, "name": folderName, "content": content},
    );
    return Folder.fromJson(response.data);
  }

  // 폴더 삭제. 다른 사람이 만든 폴더라면 폴더에서 나간다.
  Future<void> removeFolder({required int folderId}) async {
    await _dio.delete("$_path/$folderId", queryParameters: {"userId": _userId});
  }

  // 기본 폴더를 포함한 폴더 목록 조회
  Future<List<Folder>> getFolders() async {
    final response = await _dio.get("$_path/shares/users/$_userId");
    return (response.data as List).map((json) => Folder.fromJson(json)).toList();
  }

  // 폴더에 참여 중인 사용자 조회
  Future<List<User>> getUsersInFolder({required int folderId}) async {
    final response =
        await _dio.get("$_path/shares/$folderId", queryParameters: {"userId": _userId});
    return Future.wait((response.data as List)
        .map((share) => UserManagerApi().getUserByUserId(userId: share["userId"])));
  }

  // 폴더 안 전체 사진 조회
  Future<List<Photo>> getPhotosInFolder({required int folderId}) async {
    final response =
        await _dio.get("$_path/$folderId/photos", queryParameters: {"userId": _userId});
    return (response.data as List).map((json) => Photo.fromJson(json)).toList();
  }

  // 공유 폴더 초대 전송
  Future<void> sendFolderInvitation({required int folderId, required int receiverId}) async {
    await _dio.post(
      "$_path/shares",
      data: {"folderId": folderId, "senderId": _userId, "receiverId": receiverId},
    );
  }

  // 받은 공유 폴더 초대 조회
  Future<List<Notice>> getFolderInvitations() async {
    final response =
        await _dio.get("$_path/shares/notices", queryParameters: {"receiverId": _userId});
    return (response.data as List).map((json) => Notice.fromJson(json)).toList();
  }

  // 공유 폴더 초대 수락/거절
  Future<void> eventFolderInvitation({required bool isAccept, required int noticeId}) async {
    await _dio.post(
      "$_path/shares/notices/$noticeId",
      data: {"receiverId": _userId, "accept": isAccept},
    );
  }

  // 다른 폴더에 사진 저장
  Future<void> copyPhotoToOtherFolder({required int photoId, required int folderId}) async {
    await _dio.post(
      "$_path/$folderId/photos/upload",
      queryParameters: {"photoId": photoId, "userId": _userId},
    );
  }

  // 푸시 알림을 받을 기기의 토큰 저장
  Future<void> saveFcmToken(String token) async {
    await _dio.patch("$_path/fcm_token", data: {"userId": _userId, "fcmToken": token});
  }
}
