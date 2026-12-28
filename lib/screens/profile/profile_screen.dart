import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/user_config.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/screens/main_frame.dart';
import 'package:picto_frontend/screens/profile/latest_like_photos.dart';
import 'package:picto_frontend/screens/profile/profile_modify_dialog.dart';
import 'package:picto_frontend/screens/profile/profile_photo_sheet.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/section_title.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: pagePadding,
        title: const Text("프로필"),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomBarHeight + 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProfileHeader(),
            SizedBox(height: 8),
            LatestLikePhotos(),
            SizedBox(height: 12),
            _MapPhotoSettings(),
            _AccountSettings(),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ProfileViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _ProfilePhotoButton(),
              const SizedBox(width: 16),
              Expanded(
                child: Obx(
                  () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Flexible(
                            child: Text(viewModel.accountName.value, style: textTheme.titleLarge),
                          ),
                          if (!viewModel.profileActive.value) const _PrivateBadge(),
                        ],
                      ),
                      Text(viewModel.name.value, style: textTheme.bodyMedium),
                      Text(viewModel.email.value, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Obx(() {
            final intro = viewModel.intro.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                intro.isEmpty ? "아직 소개가 없어요" : intro,
                style: textTheme.bodyMedium?.copyWith(
                  color: intro.isEmpty ? PictoColors.subInk : null,
                ),
              ),
            );
          }),
          const OutlinedButton(onPressed: showProfileModifyDialog, child: Text("프로필 수정")),
        ],
      ),
    );
  }
}

// 대표 사진. 누르면 다른 사진으로 바꿀 수 있다.
class _ProfilePhotoButton extends StatelessWidget {
  const _ProfilePhotoButton();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ProfileViewModel>();
    return Tooltip(
      message: "대표 사진 바꾸기",
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: showProfilePhotoSheet,
          child: Stack(
            children: [
              Obx(
                () => UserAvatar(
                  userId: UserManagerApi().ownerId ?? 0,
                  photoId: viewModel.profilePhotoId.value,
                  size: 92,
                  photoSize: PhotoSize.thumbnail,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: PictoColors.line),
                  ),
                  child: const Icon(Icons.photo_camera, size: 16, color: PictoColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivateBadge extends StatelessWidget {
  const _PrivateBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: const BoxDecoration(color: PictoColors.surface, borderRadius: PictoRadius.small),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const Icon(Icons.lock_outline, size: 12, color: PictoColors.subInk),
          Text("비공개", style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _MapPhotoSettings extends StatelessWidget {
  const _MapPhotoSettings();

  @override
  Widget build(BuildContext context) {
    final userConfig = Get.find<UserConfig>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle("지도에 보일 사진", padding: _titlePadding),
        for (final (title, description, setting) in [
          ("내 사진", "내가 올린 사진", userConfig.showMyPhotos),
          ("폴더 사진", "공유 폴더에 다른 사람이 올린 사진", userConfig.showFolderPhotos),
          ("주변 사진", "내 위치에서 5km 안에 있는 사진", userConfig.showAroundPhotos),
          ("지역 대표 사진", "지역마다 인기 있는 사진", userConfig.showRepresentativePhotos),
        ])
          Obx(
            () => SwitchListTile(
              title: Text(title),
              subtitle: Text(description),
              value: setting.value,
              onChanged: (_) => userConfig.toggle(setting),
            ),
          ),
      ],
    );
  }
}

class _AccountSettings extends StatelessWidget {
  const _AccountSettings();

  @override
  Widget build(BuildContext context) {
    final loginViewModel = Get.find<LoginViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle("계정", padding: _titlePadding),
        const ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text("비밀번호 변경"),
          onTap: showPasswordChangePopup,
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text("로그아웃"),
          onTap: () => showConfirmDialog(
            title: "로그아웃할까요?",
            confirmText: "로그아웃",
            onConfirm: loginViewModel.logout,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text("계정 삭제"),
          iconColor: PictoColors.error,
          textColor: PictoColors.error,
          onTap: () => showWithdrawPopup(
            onDeleted: () => loginViewModel.leaveApp(withdrawn: true),
          ),
        ),
      ],
    );
  }
}

// 바로 아래 목록의 항목에 이미 위아래 여백이 있어 제목 아래를 좁힌다.
const _titlePadding = EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 4);
