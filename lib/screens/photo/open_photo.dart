import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';

/// 사진 상세 화면을 열고 조회수를 올린다. 화면을 닫으면 [onClosed]를 부른다.
Future<void> openPhoto(Photo photo, {VoidCallback? onClosed}) async {
  // 조회수를 올리지 못해도 사진은 볼 수 있어야 한다.
  PhotoManagerApi().addView(photoId: photo.photoId).ignore();
  Get.toNamed("/photo", arguments: {"photo": photo})?.then((_) => onClosed?.call());
}
