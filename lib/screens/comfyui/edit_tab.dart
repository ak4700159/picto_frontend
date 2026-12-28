import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/screens/comfyui/before_after_photo.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/comfyui/edited_photo.dart';
import 'package:picto_frontend/screens/comfyui/recent_result_photos.dart';
import 'package:picto_frontend/screens/main_frame.dart';
import 'package:picto_frontend/widgets/photo_pick_box.dart';
import 'package:picto_frontend/theme.dart';

/// 편집 한 종류의 화면. 사진을 고르고, 처리가 끝나면 전후를 비교하고 저장한다.
class EditTab extends StatelessWidget {
  const EditTab({
    super.key,
    required this.type,
    required this.description,
    required this.actionText,
    required this.progressText,
    required this.duration,
  });

  final ComfyuiPhotoType type;
  final String description;
  final String actionText;
  final String progressText;
  final String duration;

  // 단계가 바뀌어도 아래 내용이 움직이지 않도록 사진 칸의 높이는 늘 같다.
  static const double _photoHeight = 320;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ComfyuiViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final photoWidth = MediaQuery.sizeOf(context).width;
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: bottomBarHeight + 40),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: pagePadding),
          child: Obx(() {
            final job = viewModel.jobs[type];
            final result = job?.result;
            final running = job?.request != null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  result == null ? description : "좌우로 밀어 비교하고, 눌러서 크게 볼 수 있어요.",
                  style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
                ),
                const SizedBox(height: 12),
                if (job != null && result != null)
                  BeforeAfterPhoto(before: job.original, after: result, height: _photoHeight)
                else if (job != null && running)
                  _ProcessingPhoto(
                    photo: EditedPhoto(job.original, maxSize: photoWidth),
                    title: progressText,
                    duration: duration,
                  )
                else
                  PhotoPickBox(
                    height: _photoHeight,
                    title: "사진 고르기",
                    message: "$duration쯤 걸려요.",
                    onPick: () => viewModel.pickPhoto(type),
                    onClear: () => viewModel.clearJob(type),
                    photo: job == null ? null : EditedPhoto(job.original, maxSize: photoWidth),
                  ),
                if (type == ComfyuiPhotoType.removing && result == null) ...[
                  const SizedBox(height: 16),
                  _TargetField(controller: viewModel.targetController, enabled: !running),
                ],
                const SizedBox(height: 16),
                if (result != null)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => viewModel.pickPhoto(type),
                          child: const Text("다른 사진"),
                        ),
                      ),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.download, size: 20),
                          label: const Text("저장"),
                          onPressed: () => viewModel.saveToGallery(result),
                        ),
                      ),
                    ],
                  )
                else if (running)
                  OutlinedButton(
                    onPressed: () => viewModel.cancel(type),
                    child: const Text("취소"),
                  )
                else
                  ValueListenableBuilder(
                    valueListenable: viewModel.targetController,
                    builder: (context, target, _) {
                      final ready = job != null &&
                          (type == ComfyuiPhotoType.upscaling || target.text.trim().isNotEmpty);
                      return FilledButton(
                        onPressed: ready ? () => viewModel.start(type) : null,
                        child: Text(actionText),
                      );
                    },
                  ),
              ],
            );
          }),
        ),
        RecentResultPhotos(type: type),
      ],
    );
  }
}

/// 지울 대상을 적는 칸
class _TargetField extends StatelessWidget {
  const _TargetField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      textInputAction: TextInputAction.done,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      // 키보드가 올라와도 아래의 실행 버튼까지 보이게 한다.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      decoration: const InputDecoration(
        labelText: "지울 대상",
        helperText: "예: 고양이, 사람 (여러 개면 쉼표로 나눠 적어요)",
        helperMaxLines: 2,
      ),
    );
  }
}

/// 처리하는 동안 고른 사진 위에 진행 상태를 보여준다.
class _ProcessingPhoto extends StatelessWidget {
  const _ProcessingPhoto({required this.photo, required this.title, required this.duration});

  final Widget photo;
  final String title;
  final String duration;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: PictoRadius.large,
      child: SizedBox(
        height: EditTab._photoHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: PictoColors.surface, child: photo),
            ColoredBox(color: PictoColors.ink.withValues(alpha: 0.6)),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$duration쯤 걸려요. 다른 메뉴로 가면 취소돼요.",
                      style: textTheme.bodyMedium?.copyWith(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
