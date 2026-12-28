import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_cover.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/section_title.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

class FolderInfoScreen extends StatelessWidget {
  FolderInfoScreen({super.key});

  final Folder _opened = Get.arguments["folder"];

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<FolderViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text("폴더 정보")),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Obx(() {
          // 폴더를 다시 받으면 참여자와 사진 수도 바뀐다.
          final folder = viewModel.folders[_opened.folderId] ?? _opened;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 32),
            children: [
              _FolderHeader(folder: folder),
              _FolderFacts(folder: folder),
              const SizedBox(height: 12),
              SectionTitle("참여자", count: folder.users.length),
              // 나는 항상 참여자이므로, 비어 있으면 받지 못한 것이다.
              if (folder.users.isEmpty)
                EmptyView(
                  icon: Icons.cloud_off_outlined,
                  title: "참여자를 불러오지 못했어요",
                  action: OutlinedButton(onPressed: _refresh, child: const Text("다시 시도")),
                )
              else
                for (final user in folder.users)
                  _MemberTile(user: user, isGenerator: user.userId == folder.generatorId),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _refresh() async {
    if (await Get.find<FolderViewModel>().refreshFolder(_opened)) return;
    showErrorPopup("폴더 정보를 불러오지 못했습니다.");
  }
}

// 표지, 이름, 소개
class _FolderHeader extends StatelessWidget {
  const _FolderHeader({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final content = folder.content?.trim() ?? "";
    final intro = switch (folder) {
      Folder(isDefault: true) => "내가 올린 사진이 모두 모여요.",
      _ when content.isEmpty => "소개가 없어요.",
      _ => content,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          FolderCover(folder: folder, size: 96),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                const SizedBox(height: 4),
                Text(folder.displayName, style: textTheme.titleLarge),
                Text(intro, style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderFacts extends StatelessWidget {
  const _FolderFacts({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final isMine = folder.generatorId == UserManagerApi().ownerId;
    final generator = folder.getUser(folder.generatorId)?.accountName ?? "알 수 없음";
    return Container(
      margin: const EdgeInsets.fromLTRB(pagePadding, 24, pagePadding, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: PictoColors.surface,
        borderRadius: PictoRadius.medium,
      ),
      child: Column(
        children: [
          _FactRow(icon: Icons.person_outline, label: "만든 사람", value: generator),
          // 초대받은 폴더는 서버가 만든 날 대신 내가 참여한 날을 알려준다.
          _FactRow(
            icon: Icons.calendar_today_outlined,
            label: isMine ? "만든 날" : "참여한 날",
            value: formatDateKorean(folder.sharedDatetime),
          ),
          _FactRow(
            icon: Icons.photo_library_outlined,
            label: "사진",
            value: "${folder.photos.length}장",
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: PictoColors.subInk),
          const SizedBox(width: 8),
          Text(label, style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk)),
          const SizedBox(width: 16),
          Expanded(child: Text(value, style: textTheme.titleSmall, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.user, required this.isGenerator});

  final User user;
  final bool isGenerator;

  @override
  Widget build(BuildContext context) {
    // 프로필을 비공개로 한 사용자는 이름과 소개가 없다.
    final profile = [user.name, user.intro].nonNulls.where((text) => text.isNotEmpty).join(" · ");
    return ListTile(
      leading: UserAvatar(userId: user.userId, photoId: user.profilePhotoId, size: 44),
      title: Row(
        spacing: 6,
        children: [
          Flexible(
            child: Text(
              user.accountName ?? "알 수 없음",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (user.userId == UserManagerApi().ownerId)
            const _Badge("나", color: PictoColors.subInk, background: PictoColors.surface),
          if (isGenerator)
            const _Badge(
              "만든 사람",
              color: PictoColors.primary,
              background: PictoColors.primaryTint,
            ),
        ],
      ),
      subtitle: Text(
        profile.isEmpty ? "프로필을 공개하지 않았어요" : profile,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {required this.color, required this.background});

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: PictoRadius.small),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}
