import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';

import '../../config/app_config.dart';
import '../../models/folder.dart';
import '../../services/api_client.dart';
import '../../utils/popup.dart';
import '../profile/profile_view_model.dart';

class FolderListScreen extends StatelessWidget {
  FolderListScreen({super.key});

  final profileViewModel = Get.find<ProfileViewModel>();
  final folderViewModel = Get.find<FolderViewModel>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        titleSpacing: 1,
        backgroundColor: Colors.white,
        // 제목
        centerTitle: true,
        title: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Container(
            padding: EdgeInsets.all(4),
            child: Obx(() => Text(
                  "${profileViewModel.accountName.value}의 폴더",
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: TextStyle(
                    fontFamily: "NotoSansKR",
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                )),
          ),
        ),
        automaticallyImplyLeading: false,
        // 메뉴 버튼
        actions: [
          PopupMenuButton<String>(
            padding: EdgeInsets.all(0),
            menuPadding: EdgeInsets.all(0),
            color: Colors.white,
            icon: const Icon(Icons.more_vert, color: AppConfig.mainColor),
            itemBuilder: (context) => [
              PopupMenuItem(
                padding: EdgeInsets.all(4),
                onTap: () => Get.toNamed('/folder/create'),
                child: Row(
                  children: [
                    Icon(Icons.create_new_folder, color: AppConfig.mainColor),
                    const Text(
                      "  폴더 생성",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                padding: EdgeInsets.all(4),
                onTap: () => Get.toNamed('/folder/invite'),
                child: Row(
                  children: [
                    Icon(Icons.mail_lock, color: AppConfig.mainColor),
                    Text(
                      "  초대 알림 확인",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
        ],
      ),
      body: Obx(() => _getFolderList(context)),
    );
  }

  // 폴더 위젯
  Widget _getFolderWidget(Folder folder) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 1, color: Colors.grey),
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: () {
              // 폴더 사진 화면 이동
              if (folderViewModel.currentFolder.value != folder) {
                folderViewModel.changeFolder(folder);
              }
              Get.toNamed('/folder', arguments: {"folder": folder});
            },
            icon: Icon(
              folder.isDefault ? Icons.person : Icons.folder,
              color: folder.isDefault
                  ? Colors.black
                  : folder.users.length <= 1
                      ? AppConfig.mainColor
                      : Colors.blue,
              weight: 1,
              size: 60,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4.0, right: 4.0),
            child: Text(
              folder.name,
              style: TextStyle(fontWeight: FontWeight.bold, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getFolderList(BuildContext context) {
    // 기본 폴더가 맨 앞에 오고, 나머지는 오래된 순서로 보여준다.
    final folders = folderViewModel.folders.values.toList()
      ..sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return a.sharedDatetime.compareTo(b.sharedDatetime);
      });
    // 나 혼자 쓰는 폴더는 내 폴더, 둘 이상이 쓰는 폴더는 공유 폴더로 나눈다.
    bool isMyFolder(Folder folder) => folder.isDefault || folder.users.length <= 1;
    final myFolders = folders.where(isMyFolder).toList();
    final sharedFolders = folders.where((folder) => !isMyFolder(folder)).toList();
    double height = MediaQuery.sizeOf(context).height;
    double width = MediaQuery.sizeOf(context).width;

    return RefreshIndicator(
      displacement: 20,
      backgroundColor: Colors.white,
      color: AppConfig.mainColor,
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: height * 0.4,
              child: GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: myFolders.length,
                itemBuilder: (context, index) {
                  return _getFolderWidget(myFolders[index]);
                },
              ),
            ),
            Column(
              children: [
                Text(
                  "내 폴더",
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontFamily: "NotoSansKR",
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
                Container(
                  margin: EdgeInsets.all(4),
                  padding: EdgeInsets.all(20),
                  height: 3.0,
                  width: width * 0.8,
                  color: Colors.grey.shade200,
                ),
                Text(
                  "공유 폴더",
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontFamily: "NotoSansKR",
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            SizedBox(
              height: height * 0.4,
              child: GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: sharedFolders.length,
                itemBuilder: (context, index) {
                  return _getFolderWidget(sharedFolders[index]);
                },
              ),
            ),
            SizedBox(
              height: height * 0.2,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    try {
      await folderViewModel.resetFolder();
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "폴더를 불러오지 못했습니다."));
    }
  }
}
