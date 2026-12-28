import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';

/// 회원 서버. 실패하면 DioException을 던지므로 화면에서 errorMessage로 이유를 보여준다.
class UserManagerApi {
  UserManagerApi._();

  static final UserManagerApi _handler = UserManagerApi._();

  factory UserManagerApi() => _handler;

  final _dio = createPictoDio();
  static const _path = "/user-manager";

  int? get ownerId => AuthSession().ownerId;

  // ---------- 로그인 없이 부르는 요청 ----------

  // 회원가입
  Future<void> signup({
    required String email,
    required String password,
    required String name,
    required String accountName,
    required double lat,
    required double lng,
  }) async {
    await _dio.post(
      "$_path/signup",
      data: {
        "email": email,
        "password": password,
        "name": name,
        "accountName": accountName,
        "lat": lat,
        "lng": lng,
      },
      options: withoutAuth,
    );
  }

  // 로그인
  Future<void> signin(String email, String password) async {
    final response = await _dio.post(
      "$_path/signin",
      data: {"email": email, "password": password},
      options: withoutAuth,
    );
    final data = response.data["data"];
    await AuthSession().save(
      accessToken: data["accessToken"],
      refreshToken: data["refreshToken"],
      ownerId: data["userId"],
    );
  }

  // 가입할 수 있는 이메일인지 확인. 이미 가입한 이메일이면 409 오류
  Future<void> checkEmail(String email) async {
    await _dio.get("$_path/email/${Uri.encodeComponent(email)}", options: withoutAuth);
  }

  // 이메일 인증코드 전송
  Future<void> sendEmailCode(String email) async {
    await _dio.post("$_path/send-verify-email/${Uri.encodeComponent(email)}", options: withoutAuth);
  }

  // 이메일 인증코드 확인. 코드가 틀리면 그 이유를, 맞으면 null을 돌려준다.
  Future<String?> verifyEmailCode({required String email, required String code}) async {
    final response = await _dio.post(
      "$_path/verify-email",
      queryParameters: {"email": email, "code": code},
      options: withoutAuth,
    );
    return response.data["success"] ? null : response.data["message"];
  }

  // 비밀번호를 다시 정할 수 있는 링크를 메일로 전송
  Future<void> sendPasswordReset(String email) async {
    await _dio.post("$_path/send-password-reset/${Uri.encodeComponent(email)}",
        options: withoutAuth);
  }

  // ---------- 내 정보 ----------

  // 내 정보, 필터, 설정, 태그 조회
  Future<Map<String, dynamic>> getMyInfo() async {
    final response = await _dio.get("$_path/user-all/$ownerId");
    return response.data;
  }

  Future<void> modifyTags(List<String> tagNames) async {
    await _dio.put("$_path/tag", data: {"userId": ownerId, "tagNames": tagNames});
  }

  Future<void> modifyFilter({required String sort, required String period}) async {
    await _dio.patch("$_path/filter", data: {"userId": ownerId, "sort": sort, "period": period});
  }

  Future<void> modifyUserInfo({
    required String name,
    required String accountName,
    required String intro,
    required bool profileActive,
  }) async {
    await _dio.patch("$_path/user", data: {
      "name": name,
      "accountName": accountName,
      "intro": intro,
      "profileActive": profileActive,
    });
  }

  Future<void> updateProfilePhoto({required int photoId}) async {
    await _dio.put(
      "$_path/profile/photo",
      queryParameters: {"userId": ownerId, "photoId": photoId},
    );
  }

  // 비밀번호 변경. 이전 토큰은 못 쓰게 되므로 새 토큰을 저장한다.
  Future<void> changePassword({required String oldPassword, required String newPassword}) async {
    final response = await _dio.patch(
      "$_path/password",
      data: {"password": oldPassword, "newPassword": newPassword},
    );
    await AuthSession().save(
      accessToken: response.data["accessToken"],
      refreshToken: response.data["refreshToken"],
    );
  }

  // 회원 탈퇴
  Future<void> withdraw({required String password}) async {
    await _dio.delete("$_path/user", data: {"password": password});
    await AuthSession().clear();
  }

  // ---------- 다른 사용자 ----------

  Future<User> getUserByEmail({required String email}) async {
    final response = await _dio.get("$_path/users", queryParameters: {"email": email});
    return User.fromJson(response.data);
  }

  Future<User> getUserByUserId({required int userId}) async {
    final response = await _dio.get("$_path/users/$userId");
    return User.fromJson(response.data);
  }

  // 프로필 사진의 번호. 사진이 없으면 null
  Future<int?> getProfilePhotoId({required int userId}) async {
    final response = await _dio.get("$_path/profile/photo", queryParameters: {"userId": userId});
    return int.tryParse(response.data.toString());
  }
}
