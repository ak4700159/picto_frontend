import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/upload/photo_pick_box.dart';
import 'package:picto_frontend/screens/upload/upload_location_picker.dart';
import 'package:picto_frontend/screens/upload/upload_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/section_title.dart';

/// 사진을 고르고 위치와 공유 여부를 정해 올린다.
class UploadScreen extends StatelessWidget {
  const UploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uploadViewModel = Get.find<UploadViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text("사진 올리기")),
      body: Obx(
        // 올리는 동안에는 고른 내용을 바꿀 수 없다.
        () => AbsorbPointer(
          absorbing: uploadViewModel.isLoading.value,
          child: ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                child: PhotoPickBox(
                  height: 280,
                  title: "사진 고르기",
                  message: "사람이 나오거나 글자가 많은 사진,\n합성하거나 AI로 만든 사진은 올릴 수 없어요.",
                  onPick: uploadViewModel.pickSingleImage,
                  onClear: () => uploadViewModel.selectedImage.value = null,
                  photo: uploadViewModel.selectedImage.value == null
                      ? null
                      : Image.file(
                          File(uploadViewModel.selectedImage.value!.path),
                          fit: BoxFit.contain,
                        ),
                ),
              ),
              const SectionTitle("위치"),
              const UploadLocationPicker(),
              Padding(
                padding: const EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 0),
                child: _ShareSwitch(
                  value: uploadViewModel.isShared.value,
                  onChanged: (value) => uploadViewModel.isShared.value = value,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const _UploadBar(),
    );
  }
}

class _ShareSwitch extends StatelessWidget {
  const _ShareSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: PictoRadius.medium,
        side: BorderSide(color: PictoColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
        title: const Text("다른 사용자에게 공유"),
        subtitle: Text(value ? "모든 PICTO 사용자가 지도에서 볼 수 있어요." : "나만 볼 수 있어요."),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _UploadBar extends StatelessWidget {
  const _UploadBar();

  @override
  Widget build(BuildContext context) {
    final uploadViewModel = Get.find<UploadViewModel>();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: PictoColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 12),
          child: Obx(() {
            final loading = uploadViewModel.isLoading.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  loading
                      ? "사진을 검사하고 올리는 중이에요. 화면을 나가도 계속 올라가요."
                      : "올릴 수 있는 사진인지 검사해요. 몇 초에서 십여 초 걸려요.",
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                LoadingButton(
                  label: "올리기",
                  loading: loading,
                  onPressed: uploadViewModel.selectedImage.value == null
                      ? null
                      : uploadViewModel.savePhoto,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
