import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:image_picker/image_picker.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/pre_processor_service/processor_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/picker.dart';
import 'package:picto_frontend/utils/popup.dart';

class UploadViewModel extends GetxController {
  // 갤러리에서 고른 사진
  final Rxn<XFile> selectedImage = Rxn();

  // 다른 사용자의 지도에도 보여줄지. 모르고 공유하지 않도록 사진마다 끈 채로 시작한다.
  final RxBool isShared = false.obs;
  final RxBool isLoading = false.obs;

  // 저장한 위치(액자)
  final RxList<Photo> frames = <Photo>[].obs;

  // 사진을 올릴 위치로 고른 액자. 현재 위치로 올릴 때는 null
  final Rxn<Photo> selectedFrame = Rxn();

  Future<void> pickSingleImage() async {
    final images = await pickPhotos(1, original: true);
    if (images.isNotEmpty) selectedImage.value = images.first;
  }

  // 고른 사진을 검사 서버로 보내 저장한다.
  Future<void> savePhoto() async {
    final image = selectedImage.value;
    if (image == null || isLoading.value) return;
    final frame = selectedFrame.value;
    final position = frame != null
        ? LatLng(frame.lat, frame.lng)
        : Get.find<GoogleMapViewModel>().currentPosition.value;
    if (position == null) {
      showErrorPopup("현재 위치를 알 수 없습니다. 위치 권한을 켜거나 저장한 위치를 골라주세요.");
      return;
    }

    // 올리는 사이에 로그아웃했으면 결과를 알리지 않고, 새로 고른 사진도 건드리지 않는다.
    final isCurrent = AuthSession().watchLogin();
    isLoading.value = true;
    try {
      await PreProcessorApi().uploadPhoto(
        UploadRequest(
          userId: UserManagerApi().ownerId!,
          lat: position.latitude,
          lng: position.longitude,
          frameActive: false,
          sharedActive: isShared.value,
        ),
        filePath: image.path,
      );
      if (!isCurrent()) return;
      removeSelectedPhoto();
      showMsgPopup("사진을 올렸습니다.");
    } on DioException catch (e) {
      if (isCurrent()) showErrorPopup(errorMessage(e, "사진을 올리지 못했습니다."));
      return;
    } finally {
      if (isCurrent()) isLoading.value = false;
    }

    // 액자에 사진을 채웠으니 빈 액자는 지운다.
    if (frame != null) await removeFrame(frame.photoId);
    await _showUploadedPhoto();
  }

  // 새 사진을 폴더와 지도에 보여준다.
  Future<void> _showUploadedPhoto() async {
    final folderViewModel = Get.find<FolderViewModel>();
    final folder = folderViewModel.defaultFolder;
    if (folder != null) await folderViewModel.refreshFolder(folder);
    await Get.find<GoogleMapViewModel>().loadPhotos();
  }

  // 고른 사진과 위치, 공유 여부를 처음으로 되돌린다.
  void removeSelectedPhoto() {
    selectedImage.value = null;
    selectedFrame.value = null;
    isShared.value = false;
  }

  // 로그아웃할 때 모두 비운다.
  void clear() {
    removeSelectedPhoto();
    frames.clear();
    isLoading.value = false;
  }

  Future<void> loadFrames() async {
    // 다른 계정으로 로그인했을 수 있으므로 새로 받을 때까지 보여주지 않는다.
    frames.clear();
    final isCurrent = AuthSession().watchLogin();
    try {
      final latest = await PhotoStoreApi().getFrames();
      if (isCurrent()) frames.value = latest;
    } finally {
      if (!frames.contains(selectedFrame.value)) selectedFrame.value = null;
    }
  }

  Future<void> removeFrame(int photoId) async {
    final isCurrent = AuthSession().watchLogin();
    try {
      await PhotoStoreApi().deletePhoto(photoId);
      if (selectedFrame.value?.photoId == photoId) selectedFrame.value = null;
      frames.removeWhere((frame) => frame.photoId == photoId);
    } on DioException catch (e) {
      if (isCurrent()) showErrorPopup(errorMessage(e, "저장한 위치를 삭제하지 못했습니다."));
    }
  }
}
