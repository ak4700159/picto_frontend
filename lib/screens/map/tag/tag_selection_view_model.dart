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
  final RxList<String> _savedTags = <String>[].obs;
  final textController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool get isChanged => !setEquals(selectedTags.toSet(), _savedTags.toSet());

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  void initTags(List<dynamic> tags) {
    _savedTags.assignAll(tags.cast<String>());
    selectedTags.assignAll(_savedTags);
  }

  void submitTag() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    selectedTags.add(textController.text.trim());
    textController.clear();
  }

  void removeTag(String tag) => selectedTags.remove(tag);

  // 고른 태그를 저장하고 지도에 반영한다.
  Future<void> saveTags() async {
    final tags = selectedTags.toList();
    try {
      await UserManagerApi().modifyTags(tags);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "태그를 저장하지 못했습니다."));
      return;
    }
    _savedTags.assignAll(tags);
    Get.back();
    await Get.find<GoogleMapViewModel>().applyFilter();
  }
}
