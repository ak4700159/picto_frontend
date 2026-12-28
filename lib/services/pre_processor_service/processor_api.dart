import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';

/// 사진 검사 서버
class PreProcessorApi {
  PreProcessorApi._();

  static final PreProcessorApi _handler = PreProcessorApi._();

  factory PreProcessorApi() => _handler;

  final _dio = createPictoDio(timeout: const Duration(seconds: 100));

  // 사진을 검사하고 태그를 붙여 저장한다. 올릴 수 없는 사진이면 이유를 담은 400 오류
  Future<Photo> uploadPhoto(UploadRequest request, {required String filePath}) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        filePath,
        filename: filePath.split('/').last,
        contentType: MediaType.parse(lookupMimeType(filePath) ?? 'application/octet-stream'),
      ),
      'request': MultipartFile.fromString(
        request.toJson(),
        contentType: MediaType('application', 'json'),
      ),
    });
    final response = await _dio.post('/validate', data: formData);
    return Photo.fromJson(response.data);
  }
}
