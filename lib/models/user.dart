import 'dart:typed_data';

class User {
  final int userId;
  final String? accountName;

  // 프로필을 비공개로 한 다른 사용자의 이름과 소개는 null이다.
  final String? name;
  final String? intro;

  // 본인의 정보에만 있다.
  final String? email;
  final bool profileActive;
  Uint8List? userProfileData;

  User({
    required this.userId,
    this.name,
    this.email,
    this.accountName,
    this.intro,
    this.profileActive = true,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        userId: json['userId'],
        accountName: json['accountName'],
        intro: json['intro'],
        name: json['name'],
        profileActive: json['profileActive'] ?? true,
        email: json['email'],
      );
}
