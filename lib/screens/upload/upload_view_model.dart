import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:image_picker/image_picker.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/pre_processor_service/processor_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

import '../../models/photo.dart';

class UploadViewModel extends GetxController {
  final ImagePicker _picker = ImagePicker();

  // 갤러리에서 고른 사진
  final Rxn<XFile> selectedImage = Rxn();
  final RxBool isLoading = false.obs;

  // 저장해 둔 위치(액자)
  final RxList<Photo> frames = <Photo>[].obs;
  // 사진을 올릴 위치로 고른 액자. 현재 위치로 올릴 때는 null
  final Rxn<Photo> selectedFrame = Rxn();

  Future<void> pickSingleImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) selectedImage.value = image;
  }

  // 고른 사진을 검사 서버로 보내 저장한다.
  Future<void> savePhoto({required bool isShared}) async {
    final image = selectedImage.value;
    if (image == null || isLoading.value) return;
    final frame = selectedFrame.value;
    final position = frame != null
        ? LatLng(frame.lat, frame.lng)
        : Get.find<GoogleMapViewModel>().currentPosition.value;
    if (position == null) {
      _closeDialog();
      showErrorPopup("현재 위치를 알 수 없습니다. 위치 권한을 켜거나 등록된 위치를 골라주세요.");
      return;
    }

    isLoading.value = true;
    try {
      await PreProcessorApi().uploadPhoto(
        UploadRequest(
          userId: UserManagerApi().ownerId!,
          lat: position.latitude,
          lng: position.longitude,
          frameActive: false,
          sharedActive: isShared,
        ),
        filePath: image.path,
      );
      _closeDialog();
      removeSelectedPhoto();
      showMsgPopup(msg: "사진 저장에 성공했습니다!", space: 0.3);
    } on DioException catch (e) {
      _closeDialog();
      showErrorPopup(errorMessage(e, "사진을 저장하지 못했습니다."));
      return;
    } finally {
      isLoading.value = false;
    }

    // 액자에 사진을 채웠으니 빈 액자는 지운다.
    if (frame != null) await removeFrame(frame.photoId);
    await _showUploadedPhoto();
  }

  // 올리는 사이에 사용자가 창을 이미 닫았을 수도 있다.
  void _closeDialog() {
    if (Get.isDialogOpen ?? false) Get.back();
  }

  // 새 사진을 폴더와 지도에 보여준다.
  Future<void> _showUploadedPhoto() async {
    final folderViewModel = Get.find<FolderViewModel>();
    final folder = folderViewModel.defaultFolder;
    if (folder != null) await folderViewModel.refreshFolder(folder);
    await Get.find<GoogleMapViewModel>().loadPhotos();
  }

  // 고른 사진과 위치를 비운다.
  void removeSelectedPhoto() {
    selectedImage.value = null;
    selectedFrame.value = null;
  }

  Future<void> loadFrames() async {
    frames.value = await PhotoStoreApi().getFrames();
  }

  // 액자를 고르거나, 고른 액자를 다시 눌러 취소한다.
  void toggleFrame(Photo frame) {
    selectedFrame.value = selectedFrame.value == frame ? null : frame;
  }

  Future<void> removeFrame(int photoId) async {
    try {
      await PhotoStoreApi().deletePhoto(photoId);
      if (selectedFrame.value?.photoId == photoId) selectedFrame.value = null;
      frames.removeWhere((frame) => frame.photoId == photoId);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "등록된 위치를 삭제하지 못했습니다."));
    }
  }
}
