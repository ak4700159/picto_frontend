import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/main_frame.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';
import 'package:picto_frontend/widgets/section_title.dart';

class FolderListScreen extends StatelessWidget {
  const FolderListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<FolderViewModel>();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: pagePadding,
        title: const Text("폴더"),
        actions: [
          IconButton(
            tooltip: "받은 초대",
            icon: const Icon(Icons.mail_outline),
            onPressed: () => Get.toNamed('/folder/invite'),
          ),
          IconButton(
            tooltip: "폴더 만들기",
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: () => Get.toNamed('/folder/create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(viewModel),
        child: Obx(() {
          // 기본 폴더가 맨 앞에 오고, 나머지는 오래된 순서로 보여준다.
          final folders = viewModel.folders.values.toList()
            ..sort((a, b) {
              if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
              return a.sharedDatetime.compareTo(b.sharedDatetime);
            });
          final myFolders = folders.where((folder) => !folder.isShared).toList();
          final sharedFolders = folders.where((folder) => folder.isShared).toList();
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: SectionTitle("내 폴더", count: myFolders.length)),
              _FolderGrid(folders: myFolders),
              SliverToBoxAdapter(child: SectionTitle("공유 폴더", count: sharedFolders.length)),
              if (sharedFolders.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.group_outlined,
                    title: "아직 공유 폴더가 없어요",
                    message: "폴더에 친구를 초대하면 함께 사진을 모으고 대화할 수 있어요.",
                  ),
                )
              else
                _FolderGrid(folders: sharedFolders),
              const SliverPadding(padding: EdgeInsets.only(bottom: bottomBarHeight + 40)),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _refresh(FolderViewModel viewModel) async {
    try {
      await viewModel.resetFolder();
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "폴더를 불러오지 못했습니다."));
    }
  }
}

class _FolderGrid extends StatelessWidget {
  const _FolderGrid({required this.folders});

  final List<Folder> folders;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
        ),
        itemCount: folders.length,
        itemBuilder: (context, index) => _FolderCard(folder: folders[index]),
      ),
    );
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cover = folder.latestPhotos.firstOrNull;
    void open() {
      Get.find<FolderViewModel>().changeFolder(folder);
      Get.toNamed('/folder', arguments: {"folder": folder});
    }

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: cover != null
                ? PhotoThumbnail(photoId: cover.photoId, size: PhotoSize.preview, onTap: open)
                : Material(
                    color: PictoColors.primaryTint,
                    borderRadius: PictoRadius.medium,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: open,
                      child: const Center(
                        child: Icon(Icons.folder, size: 44, color: PictoColors.primary),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            folder.displayName,
            style: textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            [
              "사진 ${folder.photos.length}장",
              if (folder.isShared) "${folder.users.length}명",
            ].join(" · "),
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
