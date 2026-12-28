import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo_tag.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class TagSelectionViewModel extends GetxController {
  // 화면에서 고른 태그
  final RxSet<String> selectedTags = <String>{}.obs;

  // 서버에 저장된 태그
  final RxSet<String> savedTags = <String>{}.obs;
  final RxBool isSaving = false.obs;

  bool get isChanged => !setEquals(selectedTags.toSet(), savedTags.toSet());

  // 동물이나 풍경이 아닌 태그. 목록에 없는 태그를 전에 저장했다면 뺄 수 있도록 함께 보여준다.
  List<String> get otherTags => [
        otherTag,
        ...savedTags.where(
          (tag) => tag != otherTag && !photoTags.values.any((tags) => tags.contains(tag)),
        ),
      ];

  void initTags(List<dynamic> tags) {
    savedTags.assignAll(tags.cast<String>());
    reset();
  }

  // 저장하지 않은 내용을 버린다.
  void reset() => selectedTags.assignAll(savedTags);

  void toggle(String tag) {
    if (!selectedTags.remove(tag)) selectedTags.add(tag);
  }

  // 모두 골랐으면 모두 빼고, 아니면 모두 고른다.
  void toggleAll(List<String> tags) {
    selectedTags.containsAll(tags) ? selectedTags.removeAll(tags) : selectedTags.addAll(tags);
  }

  // 고른 태그를 저장하고 지도에 반영한다.
  Future<void> saveTags() async {
    if (isSaving.value) return;
    final tags = selectedTags.toList();
    isSaving.value = true;
    try {
      await UserManagerApi().modifyTags(tags);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "태그를 저장하지 못했습니다."));
      return;
    } finally {
      isSaving.value = false;
    }
    savedTags.assignAll(tags);
    // 저장하는 동안 알림을 눌러 다른 화면을 열었을 수 있다.
    if (Get.currentRoute == '/tag') Get.back();
    await Get.find<GoogleMapViewModel>().applyFilter();
  }
}
