import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/photo_store_service/photo_cache.dart';

/// 내려받을 사진의 크기. 원본의 가로와 세로에 곱하는 값이다.
/// 크기의 종류가 적을수록 서버와 앱이 이미 만들어 둔 사진을 다시 쓰는 일이 많아진다.
enum PhotoSize {
  avatar(0.1), // 프로필 사진
  thumbnail(0.3), // 목록과 마커
  preview(0.5), // 두 줄로 크게 보여주는 목록
  original(1); // 사진 상세 화면

  const PhotoSize(this.scale);

  final double scale;
}

/// 사진 저장 서버
class PhotoStoreApi {
  PhotoStoreApi._();

  static final PhotoStoreApi _handler = PhotoStoreApi._();

  factory PhotoStoreApi() => _handler;

  final _dio = createPictoDio(timeout: const Duration(seconds: 20));
  static const _path = "/photo-store";
  final _cache = PhotoCache<(int, PhotoSize)>(maxBytes: 64 * 1024 * 1024);

  // 이미 받아 둔 사진. 없으면 null
  Uint8List? cachedPhoto({required int photoId, required PhotoSize size}) =>
      _cache[(photoId, size)];

  // 사진 내려받기. 한 번 받은 사진은 다시 받지 않는다. 실패하면 null을 돌려준다.
  Future<Uint8List?> downloadPhoto({required int photoId, required PhotoSize size}) =>
      _cache.get((photoId, size), () => _download(photoId, size.scale));

  // 로그아웃하면 다음 사용자에게 보이지 않도록 받아 둔 사진을 모두 지운다.
  void clearCache() => _cache.clear();

  Future<Uint8List?> _download(int photoId, double scale) async {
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
    for (final size in PhotoSize.values) {
      _cache.remove((photoId, size));
    }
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
