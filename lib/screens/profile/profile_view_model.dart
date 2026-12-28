import 'package:get/get.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';

class ProfileViewModel extends GetxController {
  final RxString name = "".obs;
  final RxString email = "".obs;
  final RxString accountName = "".obs;
  final RxString intro = "".obs;
  final RxBool profileActive = true.obs;

  // 대표 사진의 식별번호. 정하지 않았으면 null
  final RxnInt profilePhotoId = RxnInt();

  void convertFromJson(Map json) {
    name.value = json["name"] ?? "";
    email.value = json["email"] ?? "";
    accountName.value = json["accountName"];
    intro.value = json["intro"] ?? "";
    profileActive.value = json["profileActive"];
    profilePhotoId.value = json["profilePhotoId"];
  }

  // 로그인한 사용자
  User toUser() => User(
        userId: UserManagerApi().ownerId!,
        name: name.value,
        email: email.value,
        accountName: accountName.value,
        intro: intro.value,
        profileActive: profileActive.value,
        profilePhotoId: profilePhotoId.value,
      );

  // 대표 사진을 바꾼다. 실패하면 DioException을 던진다.
  Future<void> changeProfilePhoto(int photoId) async {
    final isCurrent = AuthSession().watchLogin();
    await UserManagerApi().updateProfilePhoto(photoId: photoId);
    if (!isCurrent()) return;
    profilePhotoId.value = photoId;
  }

  // 대표 사진을 삭제하면 서버에서도 대표 사진이 없어진다.
  void removePhoto(int photoId) {
    if (profilePhotoId.value == photoId) profilePhotoId.value = null;
  }

  // 닉네임, 소개, 공개 여부를 바꾼다. 실패하면 DioException을 던진다.
  Future<void> modifyProfile({
    required String accountName,
    required String intro,
    required bool profileActive,
  }) async {
    final isCurrent = AuthSession().watchLogin();
    await UserManagerApi().modifyUserInfo(
      name: name.value,
      accountName: accountName,
      intro: intro,
      profileActive: profileActive,
    );
    if (!isCurrent()) return;
    this.accountName.value = accountName;
    this.intro.value = intro;
    this.profileActive.value = profileActive;
  }
}
