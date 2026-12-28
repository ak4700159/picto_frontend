import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/screens/comfyui/edited_photo.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/section_title.dart';

/// 최근 결과 사진 목록(최신순)
class RecentResultPhotos extends StatelessWidget {
  const RecentResultPhotos({super.key, required this.type});

  final ComfyuiPhotoType type;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ComfyuiViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return Obx(() {
      final photos = viewModel.previousPhotos.where((photo) => photo.type == type).toList()
        ..sort((a, b) => b.createdTime.compareTo(a.createdTime));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            "최근 결과",
            count: photos.isEmpty ? null : photos.length,
            trailing: Text(
              "${ComfyuiViewModel.maxResults}장까지 저장돼요",
              style: textTheme.bodySmall,
            ),
          ),
          if (photos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: pagePadding),
              child: Text("아직 편집한 사진이 없어요.", style: textTheme.bodySmall),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: pagePadding),
              child: Row(
                spacing: 10,
                children: [
                  for (final photo in photos)
                    _ResultTile(key: ValueKey(photo.createdTime), photo: photo),
                ],
              ),
            ),
        ],
      );
    });
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({super.key, required this.photo});

  final ComfyuiResultPhoto photo;

  static const double _size = 112;

  @override
  Widget build(BuildContext context) {
    final createdAt = DateTime.fromMillisecondsSinceEpoch(photo.createdTime);
    return MergeSemantics(
      child: Column(
        children: [
          Material(
            color: PictoColors.surface,
            borderRadius: PictoRadius.medium,
            clipBehavior: Clip.antiAlias,
            child: SizedBox.square(
              dimension: _size,
              child: InkWell(
                onTap: () => Get.toNamed('/comfyui/photo', arguments: {"data": photo.data}),
                // 칸을 꽉 채우므로 길쭉한 사진의 짧은 쪽도 흐려지지 않게 두 배로 푼다.
                child: EditedPhoto(photo.data, maxSize: _size * 2, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            DateFormat("M월 d일 HH:mm").format(createdAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
