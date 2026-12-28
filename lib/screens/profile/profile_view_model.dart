import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class ProfileViewModel extends GetxController {
  final RxString name = "".obs;
  final RxString email = "".obs;
  final RxString accountName = "".obs;
  final RxString intro = "".obs;
  final RxBool profileActive = true.obs;

  // 대표 사진의 식별번호. 정하지 않았으면 null
  final RxnInt profilePhotoId = RxnInt();
  // 대표 사진을 고르는 화면에서 선택한 사진
  final RxnInt selectedPhotoId = RxnInt();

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

  // 사진을 고르거나, 고른 사진을 다시 눌러 취소한다.
  void selectProfilePhoto(int photoId) {
    selectedPhotoId.value = selectedPhotoId.value == photoId ? null : photoId;
  }

  // 고른 사진을 대표 사진으로 적용한다.
  Future<void> applyProfilePhoto() async {
    final photoId = selectedPhotoId.value;
    if (photoId == null) return;
    selectedPhotoId.value = null;
    Get.back();
    try {
      await UserManagerApi().updateProfilePhoto(photoId: photoId);
      profilePhotoId.value = photoId;
      showMsgPopup("대표 사진을 바꿨습니다.");
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "대표 사진을 바꾸지 못했습니다."));
    }
  }

  // 대표 사진을 삭제하면 서버에서도 대표 사진이 없어진다.
  void removePhoto(int photoId) {
    if (profilePhotoId.value == photoId) profilePhotoId.value = null;
  }

  // 별칭과 한 줄 소개를 바꾼다. 실패하면 DioException을 던진다.
  Future<void> modifyProfile({required String accountName, required String intro}) async {
    await UserManagerApi().modifyUserInfo(
      name: name.value,
      accountName: accountName,
      intro: intro,
      profileActive: profileActive.value,
    );
    this.accountName.value = accountName;
    this.intro.value = intro;
  }
}
