import '../../models/photo_data.dart';

class PromptResponse {
  final String response;
  final List<PhotoData> photos;

  PromptResponse({required this.response, required this.photos});

  factory PromptResponse.fromJson(Map<String, dynamic> json) {
    return PromptResponse(
      response: json["response"],
      photos: ((json["photo_data"] ?? []) as List).map((item) => PhotoData.fromJson(item)).toList(),
    );
  }
}
