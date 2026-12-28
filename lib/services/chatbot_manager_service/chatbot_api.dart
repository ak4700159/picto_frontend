import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/services/chatbot_manager_service/prompt_response.dart';

/// 챗봇 서버. PICTO 서버와 따로 운영하므로 로그인 토큰을 보내지 않는다.
class ChatbotAPI {
  ChatbotAPI._();

  static final ChatbotAPI _handler = ChatbotAPI._();

  factory ChatbotAPI() => _handler;

  final _dio = Dio(BaseOptions(
    baseUrl: AppConfig.chatbotUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 80),
  ));

  // 프롬프트 전달. 사진은 두 장까지 보낼 수 있다.
  Future<PromptResponse> sendPrompt({
    required String query,
    required List<Uint8List> images,
    required double lat,
    required double lng,
  }) async {
    final formData = FormData.fromMap({
      "text": "$query lat:$lat lng:$lng",
      for (int i = 0; i < images.length; i++)
        "image${i + 1}": MultipartFile.fromBytes(
          images[i],
          filename: "image${i + 1}.jpg",
          contentType: MediaType("image", "jpeg"),
        ),
    });
    final response = await _dio.post("/process", data: formData);
    return PromptResponse.fromJson(response.data);
  }
}
