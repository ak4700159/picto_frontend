import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class FolderSelectionViewModel extends GetxController {
  final RxSet<int> selectedFolderIds = <int>{}.obs;
  final RxBool isCopying = false.obs;

  void toggle(int folderId) {
    if (!selectedFolderIds.remove(folderId)) selectedFolderIds.add(folderId);
  }

  /// 선택한 폴더 모두에 사진을 복사한다. 실패한 폴더는 선택된 채로 남기고 false를 돌려준다.
  Future<bool> copyPhoto({required int photoId}) async {
    if (isCopying.value) return false;
    isCopying.value = true;
    final folderViewModel = Get.find<FolderViewModel>();
    final errors = <String>[];
    for (final folderId in selectedFolderIds.toList()) {
      final folder = folderViewModel.folders[folderId];
      try {
        await FolderManagerApi().copyPhotoToOtherFolder(photoId: photoId, folderId: folderId);
        selectedFolderIds.remove(folderId);
        if (folder != null) await folderViewModel.refreshFolder(folder);
      } on DioException catch (e) {
        errors.add("${folder?.displayName ?? "폴더"}: ${errorMessage(e, "사진을 복사하지 못했습니다.")}");
      }
    }
    isCopying.value = false;

    if (errors.isNotEmpty) {
      showErrorPopup(errors.join("\n"));
      return false;
    }
    showMsgPopup("사진을 복사했습니다.");
    return true;
  }
}
