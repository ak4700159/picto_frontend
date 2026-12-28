import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class FolderSelectionViewModel extends GetxController {
  final RxSet<int> selectedFolderIds = <int>{}.obs;
  bool _copying = false;

  void toggle(int folderId) {
    if (!selectedFolderIds.remove(folderId)) selectedFolderIds.add(folderId);
  }

  // 선택한 폴더 모두에 사진을 복사한다. 실패한 폴더는 선택된 채로 남긴다.
  Future<void> copyPhoto({required int photoId}) async {
    if (_copying) return;
    if (selectedFolderIds.isEmpty) {
      showErrorPopup("사진을 복사할 폴더를 선택해주세요.");
      return;
    }

    _copying = true;
    final folderViewModel = Get.find<FolderViewModel>();
    String? error;
    for (final folderId in selectedFolderIds.toList()) {
      try {
        await FolderManagerApi().copyPhotoToOtherFolder(photoId: photoId, folderId: folderId);
        selectedFolderIds.remove(folderId);
        final folder = folderViewModel.folders[folderId];
        if (folder != null) await folderViewModel.refreshFolder(folder);
      } on DioException catch (e) {
        error = errorMessage(e, "사진을 복사하지 못했습니다.");
      }
    }
    _copying = false;

    if (error != null) {
      showErrorPopup(error);
    } else {
      Get.back();
      showMsgPopup(msg: "사진을 복사하였습니다.", space: 0.4);
    }
  }
}
