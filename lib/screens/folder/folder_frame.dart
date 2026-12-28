import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_chat_screen.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

import 'sub_screen/chat_photo/folder_photo_screen.dart';

class FolderFrame extends StatelessWidget {
  const FolderFrame({super.key});

  @override
  Widget build(BuildContext context) {
    final Folder folder = Get.arguments["folder"];
    final bool isMine = folder.generatorId == UserManagerApi().ownerId;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          scrolledUnderElevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
          backgroundColor: Colors.white,
          title: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              folder.name,
              style: TextStyle(
                fontFamily: "NotoSansKR",
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppConfig.mainColor,
              ),
            ),
          ),
          actions: [
            PopupMenuButton<String>(
              padding: EdgeInsets.all(0),
              menuPadding: EdgeInsets.all(0),
              color: Colors.white,
              icon: const Icon(Icons.more_vert, color: AppConfig.mainColor),
              itemBuilder: (context) => [
                if (!folder.isDefault)
                  PopupMenuItem(
                    padding: EdgeInsets.all(4),
                    onTap: () => showSelectionDialog(
                      context: context,
                      positiveEvent: () => _removeFolder(folder, isMine),
                      content: isMine ? "폴더를 삭제하시겠습니까?" : "폴더를 나가시겠습니까?",
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.folder_delete,
                          color: AppConfig.mainColor,
                        ),
                        Text(
                          isMine ? " 폴더 삭제" : " 폴더 나가기",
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
                if (!folder.isDefault)
                  PopupMenuItem(
                    padding: EdgeInsets.all(4),
                    onTap: () {
                      Get.find<FolderInvitationViewModel>().selectedUsers.clear();
                      Get.toNamed('/folder/invite/send', arguments: {"folderId": folder.folderId});
                    },
                    child: Row(
                      children: [
                        Icon(
                          Icons.send,
                          color: AppConfig.mainColor,
                        ),
                        Text(
                          " 초대 알림 전송",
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
                  onTap: () => Get.toNamed('/folder/info', arguments: {"folder": folder}),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info,
                        color: AppConfig.mainColor,
                      ),
                      Text(
                        " 폴더 정보",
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
          bottom: TabBar(
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.grey,
            indicator: BoxDecoration(
              color: AppConfig.mainColor,
            ),
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            labelStyle: TextStyle(
              fontFamily: "NotoSansKR",
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
            tabs: [
              Tab(text: "저장된 사진"),
              Tab(text: "채팅"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            FolderPhotoScreen(),
            FolderChatScreen(),
          ],
        ),
      ),
    );
  }

  Future<void> _removeFolder(Folder folder, bool isMine) async {
    Get.back(); // 확인 창 닫기
    try {
      await Get.find<FolderViewModel>().removeFolder(folder);
      Get.back(); // 폴더 화면에서 나가기
      showMsgPopup(msg: isMine ? "폴더가 삭제되었습니다" : "폴더를 나갔습니다.", space: 0.4);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, isMine ? "폴더를 삭제하지 못했습니다." : "폴더를 나가지 못했습니다."));
    }
  }
}
