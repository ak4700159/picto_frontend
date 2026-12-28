import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/services/comfyui_manager_service/comfyui_response.dart';

/// ComfyUI 서버. PICTO 서버와 따로 운영하므로 로그인 토큰을 보내지 않는다.
///
/// 사진을 file로 보내면 {"success": true, "result": "결과 파일 이름"}을 받고,
/// 결과 사진은 /static/results/{파일 이름}에서 내려받는다.
class ComfyuiAPI {
  ComfyuiAPI._();

  static final ComfyuiAPI _handler = ComfyuiAPI._();

  factory ComfyuiAPI() => _handler;

  final _dio = Dio(BaseOptions(
    baseUrl: AppConfig.comfyuiUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(minutes: 10),
  ));

  // 사진에서 지울 대상(예: "고양이, 사람")을 없앤다.
  Future<ComfyuiResponse> removeFromPhoto({
    required XFile original,
    required String categories,
    required CancelToken cancelToken,
  }) =>
      _process("/upload/inpaint", original, cancelToken, categories: categories);

  // 사진을 크고 선명하게 만든다.
  Future<ComfyuiResponse> upscalePhoto({
    required XFile original,
    required CancelToken cancelToken,
  }) =>
      _process("/upload/upscale", original, cancelToken);

  Future<ComfyuiResponse> _process(
    String path,
    XFile original,
    CancelToken cancelToken, {
    String? categories,
  }) async {
    final originalData = await original.readAsBytes();
    final formData = FormData.fromMap({
      "file": MultipartFile.fromBytes(
        originalData,
        filename: original.path.split('/').last,
        contentType: MediaType.parse(lookupMimeType(original.path) ?? "application/octet-stream"),
      ),
      if (categories != null) "categories": categories,
    });
    final response = await _dio.post(path, data: formData, cancelToken: cancelToken);
    if (response.data["success"] != true) {
      throw Exception("ComfyUI가 사진을 처리하지 못했습니다.");
    }
    final result = await _dio.get<List<int>>(
      "/static/results/${response.data["result"]}",
      options: Options(responseType: ResponseType.bytes),
      cancelToken: cancelToken,
    );
    return ComfyuiResponse(
      original: originalData,
      result: Uint8List.fromList(result.data!),
    );
  }
}
