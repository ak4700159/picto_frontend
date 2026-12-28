import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 폴더 화면의 사진 탭
class FolderPhotoScreen extends StatelessWidget {
  const FolderPhotoScreen({super.key, required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<FolderViewModel>();
    return Obx(() {
      if (viewModel.isLoading.value) return const LoadingView(message: "사진을 불러오고 있어요");
      final photos = viewModel.currentPhotos;
      return RefreshIndicator(
        onRefresh: () => _refresh(viewModel),
        child: photos.isEmpty
            ? CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: viewModel.isPhotoFailed.value
                        ? _FailedView(onRetry: () => _retry(viewModel))
                        : _EmptyPhotoView(isDefault: folder.isDefault),
                  ),
                ],
              )
            : GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: photos.length,
                itemBuilder: (context, index) => Semantics(
                  label: "사진 ${index + 1}",
                  child: PhotoThumbnail(
                    photoId: photos[index].photoId,
                    borderRadius: BorderRadius.zero,
                    onTap: () => openPhoto(photos[index]),
                  ),
                ),
              ),
      );
    });
  }

  Future<void> _refresh(FolderViewModel viewModel) async {
    if (!await viewModel.refreshFolder(folder)) {
      showErrorPopup("폴더 내용을 모두 불러오지 못했습니다.");
    }
  }

  Future<void> _retry(FolderViewModel viewModel) async {
    viewModel.isLoading.value = true;
    await viewModel.refreshFolder(folder);
    viewModel.isLoading.value = false;
  }
}

class _EmptyPhotoView extends StatelessWidget {
  const _EmptyPhotoView({required this.isDefault});

  final bool isDefault;

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.photo_library_outlined,
      title: isDefault ? "아직 올린 사진이 없어요" : "아직 담은 사진이 없어요",
      message: isDefault ? "사진을 올리면 모두 여기에 모여요." : "올린 사진을 열고 메뉴에서 이 폴더를 고르면 여기에 담겨요.",
      action: FilledButton(
        onPressed: () => Get.toNamed('/upload'),
        child: const Text("사진 올리기"),
      ),
    );
  }
}

class _FailedView extends StatelessWidget {
  const _FailedView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.cloud_off_outlined,
      title: "사진을 불러오지 못했어요",
      message: "네트워크 연결을 확인하고 다시 시도해 주세요.",
      action: OutlinedButton(onPressed: onRetry, child: const Text("다시 시도")),
    );
  }
}
