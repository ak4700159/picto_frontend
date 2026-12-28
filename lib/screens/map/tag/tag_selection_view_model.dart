import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo_tag.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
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

  // 고른 태그를 저장하고 지도에 반영한다. 저장하지 못하면 false
  Future<bool> saveTags() async {
    if (isSaving.value) return false;
    final tags = selectedTags.toList();
    isSaving.value = true;
    final isCurrent = AuthSession().watchLogin();
    try {
      await UserManagerApi().modifyTags(tags);
    } on DioException catch (e) {
      if (isCurrent()) showErrorPopup(errorMessage(e, "태그를 저장하지 못했습니다."));
      return false;
    } finally {
      if (isCurrent()) isSaving.value = false;
    }
    if (!isCurrent()) return false;
    savedTags.assignAll(tags);
    unawaited(Get.find<GoogleMapViewModel>().applyFilter());
    return true;
  }

  // 로그아웃할 때 저장하던 것을 잊는다. 태그는 다음에 로그인할 때 새로 받는다.
  void clear() => isSaving.value = false;
}
