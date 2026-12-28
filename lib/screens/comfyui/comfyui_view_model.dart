import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/screens/login/account_box.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/comfyui_manager_service/comfyui_api.dart';
import 'package:picto_frontend/utils/picker.dart';
import 'package:picto_frontend/utils/popup.dart';

/// 고른 사진 한 장과 그 편집 상태
class EditJob {
  EditJob({required this.photo, required this.original});

  final XFile photo;
  final Uint8List original;

  // 서버가 처리하고 있는 요청. 처리하지 않을 때는 null
  CancelToken? request;
  Uint8List? result;
}

class ComfyuiViewModel extends GetxController {
  /// 종류마다 저장하는 최근 결과의 수
  static const maxResults = 10;

  // 편집 종류마다 한 장씩 따로 처리한다. 사진을 고르지 않았으면 비어 있다.
  final RxMap<ComfyuiPhotoType, EditJob> jobs = <ComfyuiPhotoType, EditJob>{}.obs;

  // 지울 대상
  final targetController = TextEditingController();

  // 최근 결과 사진. 기기에 저장한다.
  final RxList<ComfyuiResultPhoto> previousPhotos = <ComfyuiResultPhoto>[].obs;

  // 로그인한 계정의 결과 사진을 저장하는 상자
  Box? _box;

  /// 로그인한 계정의 최근 결과를 불러온다.
  Future<void> load() async {
    final box = _box = await openAccountBox('comfyui');
    previousPhotos.value = box.values.whereType<ComfyuiResultPhoto>().toList();
  }

  /// 로그아웃할 때 모두 비운다. [deleteSaved]를 켜면 기기에 저장한 결과도 지운다.
  void clear({bool deleteSaved = false}) {
    reset();
    deleteSaved ? _box?.deleteFromDisk() : _box?.close();
    _box = null;
    previousPhotos.clear();
  }

  @override
  void onClose() {
    targetController.dispose();
    super.onClose();
  }

  Future<void> pickPhoto(ComfyuiPhotoType type) async {
    final photo = (await pickPhotos(1, original: true)).firstOrNull;
    if (photo == null) return;
    jobs[type] = EditJob(photo: photo, original: await photo.readAsBytes());
  }

  /// 고른 사진을 편집 서버에 보낸다.
  Future<void> start(ComfyuiPhotoType type) async {
    final job = jobs[type];
    if (job == null || job.request != null) return;
    final request = job.request = CancelToken();
    jobs.refresh();
    try {
      final response = await switch (type) {
        ComfyuiPhotoType.upscaling =>
          ComfyuiAPI().upscalePhoto(original: job.photo, cancelToken: request),
        ComfyuiPhotoType.removing => ComfyuiAPI().removeFromPhoto(
            original: job.photo,
            categories: targetController.text.trim(),
            cancelToken: request,
          ),
      };
      job.result = response.result;
      await _saveResult(response.result, type);
    } catch (e) {
      if (!request.isCancelled) showErrorPopup(errorMessage(e, "사진을 편집하지 못했습니다."));
    } finally {
      job.request = null;
      jobs.refresh();
    }
  }

  /// 처리를 멈추고 고른 사진은 그대로 둔다.
  void cancel(ComfyuiPhotoType type) => jobs[type]?.request?.cancel();

  /// 고른 사진과 결과를 비운다.
  void clearJob(ComfyuiPhotoType type) {
    cancel(type);
    jobs.remove(type);
    if (type == ComfyuiPhotoType.removing) targetController.clear();
  }

  /// 진행 중인 요청을 모두 취소하고 처음 상태로 돌린다.
  void reset() => ComfyuiPhotoType.values.forEach(clearJob);

  /// 편집한 사진을 갤러리에 저장한다.
  Future<void> saveToGallery(Uint8List photo) async {
    final result = await ImageGallerySaverPlus.saveImage(
      photo,
      quality: 100,
      name: "picto_${DateTime.now().millisecondsSinceEpoch}",
    );
    if (result is Map && result["isSuccess"] == true) {
      showMsgPopup("갤러리에 저장했습니다.");
    } else {
      showErrorPopup("사진을 저장하지 못했습니다.");
    }
  }

  // 결과 사진을 종류마다 최근 10장까지 저장한다.
  Future<void> _saveResult(Uint8List data, ComfyuiPhotoType type) async {
    final photo = ComfyuiResultPhoto(
      type: type,
      data: data,
      createdTime: DateTime.now().millisecondsSinceEpoch,
    );
    previousPhotos.add(photo);
    await _box?.put(photo.createdTime.toString(), photo);

    final sameType = previousPhotos.where((p) => p.type == type).toList()
      ..sort((a, b) => a.createdTime.compareTo(b.createdTime));
    if (sameType.length > maxResults) {
      final oldest = sameType.first;
      previousPhotos.remove(oldest);
      await _box?.delete(oldest.createdTime.toString());
      showMsgPopup("$maxResults장이 넘어 가장 오래된 사진을 삭제했습니다.");
    }
  }
}
