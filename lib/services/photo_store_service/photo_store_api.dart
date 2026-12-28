import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';

/// 사진 저장 서버
class PhotoStoreApi {
  PhotoStoreApi._();

  static final PhotoStoreApi _handler = PhotoStoreApi._();

  factory PhotoStoreApi() => _handler;

  final _dio = createPictoDio(timeout: const Duration(seconds: 20));
  static const _path = "/photo-store";

  // 사진 내려받기. 실패하면 null을 돌려주고, 다음에 다시 받을 수 있게 한다.
  Future<Uint8List?> downloadPhoto({required int photoId, required double scale}) async {
    try {
      final response = await _dio.get<List<int>>(
        "$_path/photos/download/$photoId",
        queryParameters: {"scale": scale},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data!);
    } on DioException {
      return null;
    }
  }

  // 사용자의 프로필 사진. 사진이 없거나 받지 못하면 null
  Future<Uint8List?> downloadUserProfile({required int userId, required double scale}) async {
    try {
      final photoId = await UserManagerApi().getProfilePhotoId(userId: userId);
      return photoId == null ? null : await downloadPhoto(photoId: photoId, scale: scale);
    } on DioException {
      return null;
    }
  }

  // 액자(위치) 저장. 5개까지 저장할 수 있고, 넘으면 409 오류
  Future<void> saveFrame(UploadRequest request) async {
    await _dio.post(
      "$_path/photos",
      data: FormData.fromMap({
        'request': MultipartFile.fromString(
          request.toJson(),
          contentType: MediaType('application', 'json'),
        ),
      }),
    );
  }

  // 사진이나 액자 삭제
  Future<void> deletePhoto(int photoId) async {
    await _dio.delete(
      "$_path/photos/$photoId",
      queryParameters: {"userId": AuthSession().ownerId},
    );
  }

  // 저장한 액자 목록
  Future<List<Photo>> getFrames() async {
    final response = await _dio.get(
      "$_path/photos/frames",
      queryParameters: {"userId": AuthSession().ownerId},
    );
    return (response.data as List).map((json) => Photo.fromJson(json)).toList();
  }

  // 좌표의 주소. 서버가 주소를 찾지 못하면 "위치 정보 없음"
  Future<String> getLocation({required double lat, required double lng}) async {
    final response = await _dio.get(
      "$_path/location",
      queryParameters: {"lat": lat, "lng": lng},
    );
    return response.data["location"];
  }
}
