import 'dart:convert';

class UploadRequest {
  final int userId;
  final double lat;
  final double lng;
  final bool frameActive;
  final bool sharedActive;

  UploadRequest({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.frameActive,
    required this.sharedActive,
  });

  String toJson() {
    return jsonEncode({
      "userId": userId,
      "lat": lat,
      "lng": lng,
      "registerTime": DateTime.now().millisecondsSinceEpoch,
      "frameActive": frameActive,
      "sharedActive": sharedActive,
    });
  }
}
