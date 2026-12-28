import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/section_title.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

class FolderInvitationSendScreen extends StatefulWidget {
  const FolderInvitationSendScreen({super.key});

  @override
  State<FolderInvitationSendScreen> createState() => _FolderInvitationSendScreenState();
}

class _FolderInvitationSendScreenState extends State<FolderInvitationSendScreen> {
  final _viewModel = Get.find<FolderInvitationViewModel>();
  final int _folderId = Get.arguments["folderId"];
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel.emailError.value = null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _addUser() async {
    final added = await _viewModel.addUser(
      email: _emailController.text.trim(),
      folderId: _folderId,
    );
    if (added && mounted) _emailController.clear();
  }

  Future<void> _send() async {
    final sent = await _viewModel.sendInvitation(folderId: _folderId);
    if (sent && mounted) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final folderName = Get.find<FolderViewModel>().folders[_folderId]?.displayName;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text("폴더에 초대")),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Text(
                    "${folderName ?? "이"} 폴더에 함께할 친구를 찾아요.",
                    style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
                  ),
                  Obx(
                    () => TextField(
                      controller: _emailController,
                      enabled: !_viewModel.isSending.value,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.search,
                      autocorrect: false,
                      onSubmitted: (_) => _addUser(),
                      onChanged: (_) => _viewModel.emailError.value = null,
                      decoration: InputDecoration(
                        labelText: "친구의 이메일",
                        errorText: _viewModel.emailError.value,
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: TextButton(
                            onPressed: _viewModel.isSearching.value ? null : _addUser,
                            child: Text(_viewModel.isSearching.value ? "찾는 중" : "추가"),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                final users = _viewModel.selectedUsers.toList();
                if (users.isEmpty) {
                  return const SingleChildScrollView(
                    padding: EdgeInsets.only(top: 24),
                    child: EmptyView(
                      icon: Icons.person_add_alt_outlined,
                      title: "아직 추가한 사람이 없어요",
                      message: "PICTO에 가입할 때 쓴 이메일로 찾을 수 있어요.",
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    SectionTitle("초대할 사람", count: users.length),
                    for (final user in users)
                      _InviteeTile(
                        user: user,
                        onDelete: _viewModel.isSending.value
                            ? null
                            : () => _viewModel.deleteUser(user.userId),
                      ),
                  ],
                );
              }),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 20),
              child: Obx(() {
                final count = _viewModel.selectedUsers.length;
                return LoadingButton(
                  label: count == 0 ? "초대하기" : "$count명 초대하기",
                  loading: _viewModel.isSending.value,
                  onPressed: count == 0 ? null : _send,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteeTile extends StatelessWidget {
  const _InviteeTile({required this.user, required this.onDelete});

  final User user;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(pagePadding, 2, 8, 2),
      iconColor: PictoColors.subInk,
      leading: UserAvatar(userId: user.userId, photoId: user.profilePhotoId, size: 44),
      title: Text(
        user.accountName ?? "알 수 없음",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      // 프로필을 비공개로 한 사용자는 이름이 없다.
      subtitle:
          user.name == null ? null : Text(user.name!, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: "초대할 사람에서 빼기",
        icon: const Icon(Icons.close),
        onPressed: onDelete,
      ),
    );
  }
}
