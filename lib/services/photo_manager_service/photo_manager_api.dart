import 'package:dio/dio.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';

/// 사진 조회, 좋아요, 조회수 서버. 실패하면 DioException을 던진다.
class PhotoManagerApi {
  PhotoManagerApi._();

  static final PhotoManagerApi _handler = PhotoManagerApi._();

  factory PhotoManagerApi() => _handler;

  final _dio = createPictoDio();
  static const _path = "/photo-manager/photos";

  int? get _userId => AuthSession().ownerId;

  Future<List<Photo>> _getPhotos(String path, Map<String, dynamic> request) async =>
      _toPhotos(await _dio.get(path, data: {"senderId": _userId, ...request}));

  List<Photo> _toPhotos(Response response) =>
      (response.data as List).map((json) => Photo.fromJson(json)).toList();

  // 반경 5km 안의 사진 조회
  Future<List<Photo>> getAroundPhotos() => _getPhotos("$_path/around", {});

  // 지역(locationType: large, middle, small)마다 인기 사진을 count장씩 조회
  Future<List<Photo>> getRepresentative({required String locationType, required int count}) =>
      _getPhotos("$_path/representative", {"locationType": locationType, "count": count});

  // 이 사진과 같은 지역(locationType: large, middle, small)의 다른 사진을 무작위로 조회
  Future<List<Photo>> getPhotosInSameRegion({
    required int photoId,
    required String locationType,
    required int count,
  }) async =>
      _toPhotos(await _dio.get("$_path/region", queryParameters: {
        "userId": _userId,
        "photoId": photoId,
        "locationType": locationType,
        "count": count,
      }));

  // 사진 한 장 조회. 삭제되었거나 볼 수 없는 사진이면 null
  Future<Photo?> getPhoto({required int photoId}) async {
    final photos = await _getPhotos(_path, {"eventType": "photo", "eventTypeId": photoId});
    return photos.isEmpty ? null : photos.first;
  }

  // 좋아요 누른 사진 전체 조회. 최근에 누른 사진부터
  Future<List<Photo>> getLikePhotos() async =>
      _toPhotos(await _dio.get("$_path/likes", queryParameters: {"userId": _userId}));

  // 좋아요 누르기. 이미 눌렀으면 취소된다.
  Future<void> clickLike({required int photoId}) async {
    await _dio.post("$_path/like", data: {"userId": _userId, "photoId": photoId});
  }

  // 좋아요를 눌렀는지 확인
  Future<bool> checkPhotoLike({required int photoId}) async {
    final response = await _dio.get("$_path/like", data: {"userId": _userId, "photoId": photoId});
    return response.data;
  }

  // 조회수 올리기
  Future<void> addView({required int photoId}) async {
    await _dio.post("$_path/view", data: {"userId": _userId, "photoId": photoId});
  }
}
