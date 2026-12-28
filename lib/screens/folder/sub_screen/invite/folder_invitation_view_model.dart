import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/notice.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';

/// 받은 초대와 보낸 사람. 보낸 사람을 찾지 못하면 sender가 null이다.
typedef Invitation = ({Notice notice, User? sender});

class FolderInvitationViewModel extends GetxController {
  // ---------- 받은 초대 ----------

  final RxList<Invitation> invitations = <Invitation>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadFailed = false.obs;

  // 서버에 답을 보내고 있는 초대의 식별번호 -> 수락하는지
  final RxMap<int, bool> answering = <int, bool>{}.obs;

  // 최근에 받은 초대부터 보여준다.
  Future<void> getInvitation() async {
    isLoading.value = true;
    isLoadFailed.value = false;
    final isCurrent = AuthSession().watchLogin();
    try {
      final notices = await FolderManagerApi().getFolderInvitations()
        ..sort((a, b) => b.createDatetime.compareTo(a.createDatetime));
      final senders = {
        for (final user in await Future.wait(
          notices.map((notice) => notice.senderId).toSet().map(_findSender),
        ))
          user?.userId: user,
      };
      if (!isCurrent()) return;
      invitations.assignAll([
        for (final notice in notices) (notice: notice, sender: senders[notice.senderId]),
      ]);
    } on DioException {
      if (isCurrent()) isLoadFailed.value = true;
    } finally {
      if (isCurrent()) isLoading.value = false;
    }
  }

  Future<User?> _findSender(int userId) async {
    try {
      return await UserManagerApi().getUserByUserId(userId: userId);
    } on DioException {
      return null;
    }
  }

  // 초대 수락/거절
  Future<void> answerInvitation(Notice notice, {required bool accept}) async {
    if (answering.containsKey(notice.noticeId)) return;
    answering[notice.noticeId] = accept;
    final isCurrent = AuthSession().watchLogin();
    try {
      await FolderManagerApi().eventFolderInvitation(isAccept: accept, noticeId: notice.noticeId);
    } on DioException catch (e) {
      if (!isCurrent()) return;
      answering.remove(notice.noticeId);
      showErrorPopup(errorMessage(e, "초대를 처리하지 못했습니다."));
      return;
    }
    if (accept && isCurrent()) {
      try {
        await Get.find<FolderViewModel>().resetFolder();
      } on DioException {
        // 이미 참여했다. 폴더 목록을 아래로 당기면 다시 받는다.
      }
    }
    if (!isCurrent()) return;
    invitations.removeWhere((invitation) => invitation.notice.noticeId == notice.noticeId);
    answering.remove(notice.noticeId);
    showMsgPopup(accept ? "'${notice.folderName}' 폴더에 참여했습니다." : "초대를 거절했습니다.");
  }

  // ---------- 초대 보내기 ----------

  // 초대 화면을 연 횟수. 앞에서 연 화면이 찾던 사용자를 가려낸다.
  int _opened = 0;

  // 초대를 보낼 사용자
  final RxList<User> selectedUsers = <User>[].obs;

  // 입력한 이메일을 추가하지 못한 이유
  final RxnString emailError = RxnString();
  final RxBool isSearching = false.obs;
  final RxBool isSending = false.obs;

  // 초대 화면을 열 때마다 이전 내용을 비운다.
  void startInviting() {
    _opened++;
    selectedUsers.clear();
    emailError.value = null;
    isSearching.value = false;
  }

  // 이메일로 찾은 사용자를 초대할 사람에 더한다. 더하지 못하면 이유를 남기고 false를 돌려준다.
  Future<bool> addUser({required String email, required int folderId}) async {
    if (isSearching.value) return false;
    emailError.value = emailValidator(email);
    if (emailError.value != null) return false;
    isSearching.value = true;
    // 찾는 사이에 초대 화면을 나갔다가 다시 열었으면 버린다.
    final opened = _opened;
    bool isCurrent() => _opened == opened;
    try {
      final user = await UserManagerApi().getUserByEmail(email: email);
      if (!isCurrent()) return false;
      final folder = Get.find<FolderViewModel>().folders[folderId];
      if (user.userId == UserManagerApi().ownerId) {
        emailError.value = "내 이메일은 추가할 수 없습니다.";
      } else if (folder?.getUser(user.userId) != null) {
        emailError.value = "이미 폴더에 참여한 사용자입니다.";
      } else if (selectedUsers.any((selected) => selected.userId == user.userId)) {
        emailError.value = "이미 추가한 사용자입니다.";
      } else {
        selectedUsers.add(user);
      }
    } on DioException catch (e) {
      if (isCurrent()) emailError.value = errorMessage(e, "사용자를 찾지 못했습니다.");
    } finally {
      if (isCurrent()) isSearching.value = false;
    }
    return emailError.value == null;
  }

  void deleteUser(int userId) {
    selectedUsers.removeWhere((user) => user.userId == userId);
  }

  /// 추가한 사용자 모두에게 초대를 보낸다. 보내지 못한 사용자는 남기고 false를 돌려준다.
  Future<bool> sendInvitation({required int folderId}) async {
    if (isSending.value) return false;
    isSending.value = true;
    final isCurrent = AuthSession().watchLogin();
    final receivers = selectedUsers.toList();
    final errors = <String>[];
    for (final user in receivers) {
      try {
        await FolderManagerApi().sendFolderInvitation(folderId: folderId, receiverId: user.userId);
        if (!isCurrent()) return false;
        selectedUsers.remove(user);
      } on DioException catch (e) {
        if (!isCurrent()) return false;
        errors.add("${user.accountName ?? "알 수 없음"}: ${errorMessage(e, "초대를 보내지 못했습니다.")}");
      }
    }
    isSending.value = false;

    if (errors.isNotEmpty) {
      showErrorPopup(errors.join("\n"));
      return false;
    }
    showMsgPopup("${receivers.length}명에게 초대를 보냈습니다.");
    return true;
  }

  // 로그아웃할 때 모두 비운다.
  void clear() {
    startInviting();
    isSending.value = false;
    invitations.clear();
    answering.clear();
    isLoading.value = false;
    isLoadFailed.value = false;
  }
}
