import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_cover.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 사진 한 장을 담을 폴더를 고르는 화면
class FolderSelectionScreen extends StatelessWidget {
  FolderSelectionScreen({super.key});

  final int _photoId = Get.arguments["photoId"];

  Future<void> _copy(BuildContext context) async {
    final copied = await Get.find<FolderSelectionViewModel>().copyPhoto(photoId: _photoId);
    if (copied && context.mounted) closeScreen(context);
  }

  @override
  Widget build(BuildContext context) {
    final folderViewModel = Get.find<FolderViewModel>();
    final viewModel = Get.find<FolderSelectionViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text("폴더에 담기")),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Obx(() {
              final folders = folderViewModel.folders.values.toList()
                ..sort((a, b) => a.name.compareTo(b.name));
              bool hasPhoto(Folder folder) =>
                  folderViewModel.isPhotoInFolder(folderId: folder.folderId, photoId: _photoId);
              final available = folders.where((folder) => !hasPhoto(folder)).toList();
              return ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  _PhotoHeader(photoId: _photoId),
                  if (available.isEmpty)
                    EmptyView(
                      icon: Icons.create_new_folder_outlined,
                      title: "담을 수 있는 폴더가 없어요",
                      message: "새 폴더를 만들면 이 사진을 담을 수 있어요.",
                      action: OutlinedButton(
                        onPressed: () => Get.toNamed('/folder/create'),
                        child: const Text("폴더 만들기"),
                      ),
                    ),
                  for (final folder in available)
                    _FolderTile(
                      folder: folder,
                      selected: viewModel.selectedFolderIds.contains(folder.folderId),
                      onToggle: viewModel.isCopying.value
                          ? null
                          : () => viewModel.toggle(folder.folderId),
                    ),
                  for (final folder in folders.where(hasPhoto)) _SavedFolderTile(folder: folder),
                ],
              );
            }),
          ),
          const Divider(),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 20),
            child: Obx(() {
              final count = viewModel.selectedFolderIds.length;
              return LoadingButton(
                label: count == 0 ? "담을 폴더를 골라주세요" : "$count개 폴더에 담기",
                loading: viewModel.isCopying.value,
                onPressed: count == 0 ? null : () => _copy(context),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.photoId});

  final int photoId;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 16),
      child: Row(
        spacing: 16,
        children: [
          SizedBox.square(dimension: 72, child: PhotoThumbnail(photoId: photoId)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text("이 사진을 어디에 담을까요?", style: textTheme.titleMedium),
                Text(
                  "여러 폴더를 한 번에 고를 수 있어요.",
                  style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({required this.folder, required this.selected, required this.onToggle});

  final Folder folder;
  final bool selected;

  /// 담는 동안에는 null이고, 아무것도 누를 수 없다.
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onToggle,
      tileColor: selected ? PictoColors.surface : null,
      iconColor: PictoColors.subInk,
      contentPadding: const EdgeInsets.fromLTRB(pagePadding, 4, 8, 4),
      leading: FolderCover(folder: folder, size: 52),
      title: Text(folder.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          "사진 ${folder.photos.length}장",
          if (folder.isShared) "${folder.users.length}명",
        ].join(" · "),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: "폴더 정보",
            icon: const Icon(Icons.info_outline),
            onPressed: onToggle == null
                ? null
                : () => Get.toNamed('/folder/info', arguments: {"folder": folder}),
          ),
          Checkbox(
            value: selected,
            onChanged: onToggle == null ? null : (_) => onToggle!(),
          ),
        ],
      ),
    );
  }
}

// 사진이 이미 들어 있어 고를 수 없는 폴더
class _SavedFolderTile extends StatelessWidget {
  const _SavedFolderTile({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.5,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 4),
        leading: FolderCover(folder: folder, size: 52),
        title: Text(folder.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text("사진 ${folder.photos.length}장"),
        trailing: Text("이미 있어요", style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}
