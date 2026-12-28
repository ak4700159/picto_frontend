import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/photo_image.dart';

import '../../../../config/app_config.dart';

class FolderPhotoScreen extends StatelessWidget {
  FolderPhotoScreen({super.key});

  final folderViewModel = Get.find<FolderViewModel>();

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => folderViewModel.loadingComplete.value
          ? RefreshIndicator(
              displacement: 20,
              backgroundColor: Colors.white,
              color: AppConfig.mainColor,
              onRefresh: _refresh,
              child: Obx(() => GridView.builder(
                    padding: const EdgeInsets.all(10),
                    physics: const AlwaysScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: folderViewModel.currentMarkers.length,
                    itemBuilder: (context, index) =>
                        _getPhotoTile(folderViewModel.currentMarkers[index]),
                  )),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    children: [
                      const Text(
                        "사진을 불러오는 중입니다.",
                        style: TextStyle(
                          fontFamily: "NotoSansKR",
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _refresh() async {
    final folder = folderViewModel.currentFolder.value;
    if (folder != null && !await folderViewModel.refreshFolder(folder)) {
      showErrorPopup("폴더 내용을 모두 불러오지 못했습니다.");
    }
  }

  Widget _getPhotoTile(PictoMarker marker) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: GestureDetector(
            onTap: () => openPhoto(marker.photo),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: PhotoImage(imageData: marker.imageData),
              ),
            ),
          ),
        );
      },
    );
  }
}
