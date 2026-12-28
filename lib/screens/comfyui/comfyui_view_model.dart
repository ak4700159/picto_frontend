import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/comfyui_manager_service/comfyui_api.dart';
import 'package:picto_frontend/services/comfyui_manager_service/comfyui_response.dart';
import 'package:picto_frontend/utils/popup.dart';

class ComfyuiViewModel extends GetxController {
  static const _maxResults = 10;

  // 진행 중이거나 끝난 작업. 화면이 다시 그려져도 요청은 한 번만 보낸다.
  Rxn<Future<ComfyuiResponse>> upscaleJob = Rxn();
  Rxn<Future<ComfyuiResponse>> removeJob = Rxn();

  // 영역을 지울 사진과 지울 대상
  Rxn<XFile> photoToRemove = Rxn();
  RxString currentPrompt = "".obs;
  final textController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  CancelToken _cancelToken = CancelToken();

  // 최근 결과 사진. 기기에 저장한다.
  RxList<ComfyuiResultPhoto> previousPhotos = <ComfyuiResultPhoto>[].obs;
  late Box box;

  @override
  void onInit() async {
    super.onInit();
    box = await Hive.openBox('comfyui');
    previousPhotos.addAll(box.values.whereType<ComfyuiResultPhoto>());
  }

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  // 업스케일링할 사진을 고르면 바로 시작한다.
  Future<void> upscalePhoto() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    upscaleJob.value = _run(
      ComfyuiPhotoType.upscaling,
      ComfyuiAPI().upscalePhoto(original: image, cancelToken: _cancelToken),
    );
  }

  Future<void> selectPhotoToRemove() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) photoToRemove.value = image;
  }

  void removeFromPhoto() {
    if (removeJob.value != null) return;
    // 키보드의 완료 버튼을 누르지 않고 바로 보내기를 누른 경우
    if (textController.text.trim().isNotEmpty) saveCategories(textController.text);
    if (currentPrompt.isEmpty) {
      showErrorPopup("지우고 싶은 카테고리를 입력해주세요!");
    } else if (photoToRemove.value == null) {
      showErrorPopup("지우고 싶은 사진을 선택해주세요");
    } else {
      removeJob.value = _run(
        ComfyuiPhotoType.removing,
        ComfyuiAPI().removeFromPhoto(
          original: photoToRemove.value!,
          categories: currentPrompt.value,
          cancelToken: _cancelToken,
        ),
      );
    }
  }

  Future<ComfyuiResponse> _run(ComfyuiPhotoType type, Future<ComfyuiResponse> request) {
    final job = request.then((response) async {
      await _saveResult(response.result, type);
      return response;
    });
    // 화면을 떠난 뒤에 실패해도 앱 오류로 남지 않게 한다. 화면은 FutureBuilder가 따로 처리한다.
    job.then((_) {}, onError: (Object e) {
      if (e is! DioException || !CancelToken.isCancel(e)) {
        showErrorPopup(errorMessage(e, "사진을 처리하지 못했습니다."));
      }
    });
    return job;
  }

  // 진행 중인 요청을 취소하고 처음 상태로 돌린다.
  void reset() {
    _cancelToken.cancel();
    _cancelToken = CancelToken();
    upscaleJob.value = null;
    removeJob.value = null;
    photoToRemove.value = null;
    currentPrompt.value = "";
    textController.clear();
  }

  // 지울 대상 저장
  void saveCategories(String value) {
    currentPrompt.value = value.trim();
    textController.clear();
  }

  // 결과 사진을 종류마다 최근 10장까지 저장한다.
  Future<void> _saveResult(Uint8List data, ComfyuiPhotoType type) async {
    final photo = ComfyuiResultPhoto(
      type: type,
      data: data,
      createdTime: DateTime.now().millisecondsSinceEpoch,
    );
    await box.put(photo.createdTime.toString(), photo);
    previousPhotos.add(photo);

    final sameType = previousPhotos.where((p) => p.type == type).toList()
      ..sort((a, b) => a.createdTime.compareTo(b.createdTime));
    if (sameType.length > _maxResults) {
      final oldest = sameType.first;
      previousPhotos.remove(oldest);
      await box.delete(oldest.createdTime.toString());
      showMsgPopup(msg: "10장이 넘어 가장 오래된 사진을 삭제했습니다.", space: 0.4);
    }
  }
}
