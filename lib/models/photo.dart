import 'package:picto_frontend/services/auth_session.dart';

// 주소를 찾지 못한 사진에 서버가 붙이는 이름
const unknownLocation = "위치 정보 없음";

class Photo {
  final int photoId;
  final int? userId;
  final double lat;
  final double lng;
  final String location;

  // 사진을 저장한 시각
  final int? updateDatetime;
  final int likes;
  final int views;
  final String tag;

  Photo({
    required this.photoId,
    required this.userId,
    required this.lat,
    required this.lng,
    required this.location,
    required this.tag,
    this.likes = 0,
    this.views = 0,
    this.updateDatetime,
  });

  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      photoId: json['photoId'],
      userId: json['userId'] ?? AuthSession().ownerId,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      location: json['location'] ?? unknownLocation,
      updateDatetime: json['updateDatetime'] ?? json['uploadTime'],
      likes: json['likes'] ?? 0,
      views: json['views'] ?? 0,
      tag: json['tag'] ?? "",
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Photo && photoId == other.photoId;

  @override
  int get hashCode => photoId.hashCode;
}
