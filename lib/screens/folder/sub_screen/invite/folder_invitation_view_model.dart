import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/notice.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class FolderInvitationViewModel extends GetxController {
  // 받은 초대
  final RxList<Notice> notices = <Notice>[].obs;

  // 초대를 보낼 사용자
  final RxList<User> selectedUsers = <User>[].obs;
  final formKey = GlobalKey<FormState>();
  final textController = TextEditingController();

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  // 이메일로 찾은 사용자를 초대 목록에 추가
  Future<void> submitEmail(String? input) async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    try {
      final user = await UserManagerApi().getUserByEmail(email: input!);
      textController.clear();
      if (user.userId == UserManagerApi().ownerId) {
        showErrorPopup("사용자 본인은 초대할 수 없습니다.");
      } else if (!selectedUsers.any((selected) => selected.userId == user.userId)) {
        selectedUsers.add(user);
      }
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "사용자를 찾지 못했습니다."));
    }
  }

  void deleteUser(int userId) {
    selectedUsers.removeWhere((user) => user.userId == userId);
  }

  // 받은 초대 불러오기
  Future<void> getInvitation() async {
    try {
      notices.assignAll(await FolderManagerApi().getFolderInvitations());
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "초대 목록을 불러오지 못했습니다."));
    }
  }

  // 초대 수락/거절
  Future<void> eventInvitation(Notice target, bool isAccept) async {
    try {
      await FolderManagerApi().eventFolderInvitation(
        isAccept: isAccept,
        noticeId: target.noticeId,
      );
      notices.removeWhere((notice) => notice.noticeId == target.noticeId);
      if (isAccept) await Get.find<FolderViewModel>().resetFolder();
      showMsgPopup(msg: isAccept ? "공유 폴더를 추가하였습니다." : "공유 폴더를 거절하였습니다.", space: 0.4);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "초대를 처리하지 못했습니다."));
    }
  }

  // 선택한 사용자 모두에게 초대를 보낸다. 보내지 못한 사용자는 목록에 남긴다.
  Future<void> sendInvitation({required int folderId}) async {
    if (selectedUsers.isEmpty) {
      showErrorPopup("초대할 사용자의 이메일을 입력해주세요.");
      return;
    }
    String? error;
    for (final user in selectedUsers.toList()) {
      try {
        await FolderManagerApi().sendFolderInvitation(folderId: folderId, receiverId: user.userId);
        selectedUsers.remove(user);
      } on DioException catch (e) {
        error = errorMessage(e, "초대를 보내지 못했습니다.");
      }
    }
    if (error != null) {
      showErrorPopup(error);
    } else {
      showMsgPopup(msg: "공유 초대하였습니다.", space: 0.4);
    }
  }
}
