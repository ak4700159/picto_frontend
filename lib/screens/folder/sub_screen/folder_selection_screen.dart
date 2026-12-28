import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/map/top_box.dart';
import 'package:picto_frontend/utils/functions.dart';

import '../../../models/folder.dart';

class FolderSelectionScreen extends StatelessWidget {
  FolderSelectionScreen({super.key});

  final int selectedPhotoId = Get.arguments["photoId"];
  final viewModel = Get.find<FolderSelectionViewModel>();
  final folderViewModel = Get.find<FolderViewModel>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_copy,
              color: PictoColors.primary,
            ),
            Text(
              "  폴더 선택 후 복사",
              style: TextStyle(
                fontFamily: "NotoSansKR",
                fontWeight: FontWeight.w500,
                fontSize: 16,
                color: Colors.black,
              ),
            )
          ],
        ),
      ),
      body: Column(
        children: [
          TopBox(size: 0.05),
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: SingleChildScrollView(
              child: Column(
                children: _getFolderList(context),
              ),
            ),
          ),
          TopBox(size: 0.05),
          SizedBox(
            width: MediaQuery.sizeOf(context).width * 0.8,
            height: MediaQuery.sizeOf(context).height * 0.07,
            child: FloatingActionButton(
              onPressed: () => viewModel.copyPhoto(photoId: selectedPhotoId),
              backgroundColor: PictoColors.primary,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Icon(
                    Icons.drive_file_move,
                    color: Colors.white,
                  ),
                  Text(
                    "   복사",
                    style: TextStyle(
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  List<Widget> _getFolderList(BuildContext context) {
    final folders = folderViewModel.folders.values.toList();

    // 1. 정렬 기준에 따라 정렬
    folders.sort((a, b) {
      // "default" 폴더는 항상 최상단
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;

      // 이미 사진이 존재하는 폴더는 상위로
      bool aHasPhoto =
          folderViewModel.isPhotoInFolder(folderId: a.folderId, photoId: selectedPhotoId);
      bool bHasPhoto =
          folderViewModel.isPhotoInFolder(folderId: b.folderId, photoId: selectedPhotoId);

      if (aHasPhoto && !bHasPhoto) return -1;
      if (!aHasPhoto && bHasPhoto) return 1;

      // 그 외는 이름 기준 오름차순
      return a.name.compareTo(b.name);
    });

    return folders.map((folder) => _getFolderTile(folder, context)).toList();
  }

  Widget _getFolderTile(Folder folder, BuildContext context) {
    return Container(
      margin: EdgeInsets.all(8),
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey,
            blurRadius: 1, // 흐림 정도
            spreadRadius: 0, // 그림자 확산 정도
            offset: Offset(0, 0), // 그림자 위치 조정
          )
        ],
        color: Colors.white,
      ),
      child: Obx(() =>
          !folderViewModel.isPhotoInFolder(folderId: folder.folderId, photoId: selectedPhotoId)
              ? Row(
                  children: [
                    IconButton(
                        onPressed: () {
                          // 폴더 정보 화면으로 이동
                          Get.toNamed('/folder/info', arguments: {
                            "folder": folder,
                          });
                        },
                        icon: Icon(
                          Icons.info,
                          color: PictoColors.primary,
                        )),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "[폴더명] ${folder.name}",
                            style: TextStyle(
                              fontFamily: "NotoSansKR",
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            "[생성 시점] ${formatDate(folder.sharedDatetime)}",
                            style: TextStyle(
                              fontFamily: "NotoSansKR",
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            "[생성자 계정명] ${folder.getUser(folder.generatorId)?.accountName ?? "알 수 없음"}",
                            style: TextStyle(
                              fontFamily: "NotoSansKR",
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                              color: Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Checkbox(
                      value: viewModel.selectedFolderIds.contains(folder.folderId),
                      onChanged: (_) => viewModel.toggle(folder.folderId),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Text(
                      " \"${folder.name}\" 폴더에는 사진이 존재합니다.",
                      style: TextStyle(
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: Colors.black,
                      ),
                    ),
                  ],
                )),
    );
  }
}
