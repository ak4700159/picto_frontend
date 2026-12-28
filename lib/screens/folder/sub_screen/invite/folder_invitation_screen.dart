import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/sub_screen/invite/folder_invitation_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

class FolderInvitationScreen extends StatefulWidget {
  const FolderInvitationScreen({super.key});

  @override
  State<FolderInvitationScreen> createState() => _FolderInvitationScreenState();
}

class _FolderInvitationScreenState extends State<FolderInvitationScreen> {
  final _viewModel = Get.find<FolderInvitationViewModel>();

  @override
  void initState() {
    super.initState();
    // 지난번에 받은 목록에는 이미 취소된 초대가 있을 수 있다.
    _viewModel.invitations.clear();
    _viewModel.getInvitation();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("받은 초대")),
      body: RefreshIndicator(
        onRefresh: _viewModel.getInvitation,
        child: Obx(() {
          final invitations = _viewModel.invitations.toList();
          final loadError = _viewModel.loadError.value;
          final Widget? notice;
          if (loadError != null) {
            notice = EmptyView(
              icon: Icons.cloud_off_outlined,
              title: "초대를 불러오지 못했어요",
              message: loadError,
              action: OutlinedButton(
                onPressed: _viewModel.getInvitation,
                child: const Text("다시 시도"),
              ),
            );
          } else if (invitations.isNotEmpty) {
            notice = null;
          } else if (_viewModel.isLoading.value) {
            notice = const LoadingView();
          } else {
            notice = const EmptyView(
              icon: Icons.mail_outline,
              title: "받은 초대가 없어요",
              message: "친구가 폴더에 초대하면 여기에서 수락할 수 있어요.",
            );
          }
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (notice != null)
                SliverFillRemaining(hasScrollBody: false, child: notice)
              else
                SliverSafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 32),
                  sliver: SliverList.separated(
                    itemCount: invitations.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _InvitationCard(invitation: invitations[index]),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({required this.invitation});

  final Invitation invitation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final viewModel = Get.find<FolderInvitationViewModel>();
    final (:notice, :sender) = invitation;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: PictoColors.line),
        borderRadius: PictoRadius.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              UserAvatar(userId: notice.senderId, photoId: sender?.profilePhotoId, size: 44),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(notice.folderName, style: textTheme.titleMedium),
                    Text(
                      "${sender?.accountName ?? "알 수 없는 사용자"}님이 초대했어요",
                      style: textTheme.bodyMedium,
                    ),
                    Text(formatDateKorean(notice.createDatetime), style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Obx(() {
            final accepting = viewModel.answering[notice.noticeId];
            return Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: accepting != null
                        ? null
                        : () => viewModel.answerInvitation(notice, accept: false),
                    child: Text(accepting == false ? "거절하는 중" : "거절"),
                  ),
                ),
                Expanded(
                  child: LoadingButton(
                    label: "수락",
                    loading: accepting == true,
                    onPressed: accepting != null
                        ? null
                        : () => viewModel.answerInvitation(notice, accept: true),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
