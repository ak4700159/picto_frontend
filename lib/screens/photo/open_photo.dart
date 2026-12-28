import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

/// 사진 상세 화면을 열고 조회수를 올린다.
Future<void> openPhoto(Photo photo) async {
  try {
    final user = await UserManagerApi().getUserByUserId(userId: photo.userId!);
    // 조회수를 올리지 못해도 사진은 볼 수 있어야 한다.
    PhotoManagerApi().addView(photoId: photo.photoId).ignore();
    Get.toNamed("/photo", arguments: {"photo": photo, "user": user});
  } catch (e) {
    showErrorPopup(errorMessage(e, "사진 정보를 불러오지 못했습니다."));
  }
}
