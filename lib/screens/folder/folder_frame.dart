import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_chat_screen.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_photo_screen.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';

/// 폴더 하나의 사진과 채팅
class FolderFrame extends StatefulWidget {
  const FolderFrame({super.key});

  @override
  State<FolderFrame> createState() => _FolderFrameState();
}

class _FolderFrameState extends State<FolderFrame> with SingleTickerProviderStateMixin {
  final Folder _folder = Get.arguments["folder"];

  // 탭을 옮기면 키보드를 내린다.
  late final _tabController = TabController(length: 2, vsync: this)
    ..addListener(() => FocusManager.instance.primaryFocus?.unfocus());

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) Get.find<FolderViewModel>().leaveFolder();
      },
      child: Scaffold(
        appBar: AppBar(
          title: _FolderTitle(folder: _folder),
          actions: [_FolderMenu(folder: _folder), const SizedBox(width: 4)],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [Tab(text: "사진"), Tab(text: "채팅")],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            FolderPhotoScreen(folder: _folder),
            FolderChatScreen(folder: _folder),
          ],
        ),
      ),
    );
  }
}

class _FolderTitle extends StatelessWidget {
  const _FolderTitle({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          folder.displayName,
          style: textTheme.titleMedium?.copyWith(fontSize: 18, height: 1.3),
          overflow: TextOverflow.ellipsis,
        ),
        Obx(() {
          // 사진과 참여자는 폴더 목록을 서버와 맞출 때마다 바뀐다.
          final latest = Get.find<FolderViewModel>().folders[folder.folderId] ?? folder;
          return Text(
            [
              "사진 ${latest.photos.length}장",
              if (latest.isShared) "${latest.users.length}명",
            ].join(" · "),
            style: textTheme.bodySmall?.copyWith(height: 1.3),
          );
        }),
      ],
    );
  }
}

class _FolderMenu extends StatelessWidget {
  const _FolderMenu({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final isMine = folder.generatorId == UserManagerApi().ownerId;
    return PopupMenuButton<void>(
      tooltip: "폴더 메뉴",
      position: PopupMenuPosition.under,
      itemBuilder: (context) => [
        if (!folder.isDefault)
          PopupMenuItem(
            onTap: () => Get.toNamed(
              '/folder/invite/send',
              arguments: {"folderId": folder.folderId},
            ),
            child: const _MenuLabel(icon: Icons.person_add_alt, text: "친구 초대"),
          ),
        PopupMenuItem(
          onTap: () => Get.toNamed('/folder/info', arguments: {"folder": folder}),
          child: const _MenuLabel(icon: Icons.info_outline, text: "폴더 정보"),
        ),
        if (!folder.isDefault)
          PopupMenuItem(
            onTap: () => showConfirmDialog(
              title: isMine ? "폴더를 삭제할까요?" : "폴더에서 나갈까요?",
              message: isMine
                  ? "함께 쓰는 친구에게서도 폴더와 대화가 사라져요. 올린 사진은 '내 사진'에 그대로 남아요."
                  : "다시 들어오려면 초대를 받아야 해요.",
              confirmText: isMine ? "삭제" : "나가기",
              destructive: true,
              onConfirm: () => _remove(isMine),
            ),
            child: _MenuLabel(
              icon: isMine ? Icons.delete_outline : Icons.logout,
              text: isMine ? "폴더 삭제" : "폴더 나가기",
              color: PictoColors.error,
            ),
          ),
      ],
    );
  }

  Future<void> _remove(bool isMine) async {
    final viewModel = Get.find<FolderViewModel>();
    final isCurrent = AuthSession().watchLogin();
    try {
      await viewModel.removeFolder(folder);
      if (!isCurrent()) return;
      // 지우는 동안 연 화면까지 닫는다. 이 폴더에서 이미 나갔으면 다른 화면을 닫지 않는다.
      if (viewModel.currentFolder.value == folder) {
        Get.until((route) => route.settings.name == '/folder');
        Get.back();
      }
      showMsgPopup(isMine ? "폴더를 삭제했습니다." : "폴더에서 나갔습니다.");
    } on DioException catch (e) {
      // 두 번 눌러 이미 지운 폴더의 실패는 알리지 않는다.
      if (!isCurrent() || !viewModel.folders.containsKey(folder.folderId)) return;
      showErrorPopup(errorMessage(e, isMine ? "폴더를 삭제하지 못했습니다." : "폴더에서 나가지 못했습니다."));
    }
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.text, this.color = PictoColors.ink});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Icon(icon, size: 20, color: color),
        Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
      ],
    );
  }
}
