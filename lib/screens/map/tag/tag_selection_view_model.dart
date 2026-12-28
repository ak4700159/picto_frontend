import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class TagSelectionViewModel extends GetxController {
  // 화면에서 고른 태그
  final RxList<String> selectedTags = <String>[].obs;

  // 서버에 저장된 태그
  final RxList<String> savedTags = <String>[].obs;
  final RxBool isSaving = false.obs;
  final textController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool get isChanged => !setEquals(selectedTags.toSet(), savedTags.toSet());

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  void initTags(List<dynamic> tags) {
    savedTags.assignAll(tags.cast<String>());
    reset();
  }

  // 저장하지 않은 내용을 버린다.
  void reset() {
    selectedTags.assignAll(savedTags);
    textController.clear();
  }

  // 입력한 태그를 더한다. 쓸 수 없는 태그이면 이유를 보여주고 false를 돌려준다.
  bool submitTag() {
    if (!(formKey.currentState?.validate() ?? false)) return false;
    selectedTags.add(textController.text.trim());
    textController.clear();
    return true;
  }

  void removeTag(String tag) => selectedTags.remove(tag);

  // 고른 태그를 저장하고 지도에 반영한다.
  Future<void> saveTags() async {
    if (isSaving.value) return;
    // 입력만 하고 더하지 않은 태그도 함께 저장한다.
    if (textController.text.trim().isNotEmpty && !submitTag()) return;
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
    Get.back();
    await Get.find<GoogleMapViewModel>().applyFilter();
  }
}
