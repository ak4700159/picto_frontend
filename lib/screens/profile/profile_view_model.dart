import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class ProfileViewModel extends GetxController {
  final RxString name = "".obs;
  final RxString email = "".obs;
  final RxString accountName = "".obs;
  final RxString intro = "".obs;
  final RxBool profileActive = true.obs;

  // 대표 사진. 정하지 않았으면 null
  final Rxn<Uint8List> profilePhoto = Rxn();
  // 대표 사진을 고르는 화면에서 선택한 사진
  final Rxn<PictoMarker> selectedPictoMarker = Rxn();

  Future<void> convertFromJson(Map json) async {
    name.value = json["name"] ?? "";
    email.value = json["email"] ?? "";
    accountName.value = json["accountName"];
    intro.value = json["intro"] ?? "";
    profileActive.value = json["profileActive"];
    profilePhoto.value =
        await PhotoStoreApi().downloadUserProfile(userId: json["userId"], scale: 0.5);
  }

  // 사진을 고르거나, 고른 사진을 다시 눌러 취소한다.
  void selectProfilePhoto(PictoMarker marker) {
    final isSelected = selectedPictoMarker.value?.photo.photoId == marker.photo.photoId;
    selectedPictoMarker.value = isSelected ? null : marker;
  }

  // 고른 사진을 대표 사진으로 적용한다.
  Future<void> applyProfilePhoto() async {
    final marker = selectedPictoMarker.value;
    if (marker == null) return;
    selectedPictoMarker.value = null;
    Get.back();
    try {
      await UserManagerApi().updateProfilePhoto(photoId: marker.photo.photoId);
      profilePhoto.value = marker.imageData;
      showMsgPopup(msg: "대표 사진이 업데이트되었습니다.", space: 0.4);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "대표 사진을 업데이트하지 못했습니다."));
    }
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
