import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/folder.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/chat_photo/folder_chat_bubble.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_view.dart';

/// 폴더 화면의 채팅 탭. 다른 탭에 다녀와도 읽던 위치와 쓰던 글을 그대로 둔다.
class FolderChatScreen extends StatefulWidget {
  const FolderChatScreen({super.key, required this.folder});

  final Folder folder;

  @override
  State<FolderChatScreen> createState() => _FolderChatScreenState();
}

class _FolderChatScreenState extends State<FolderChatScreen> with AutomaticKeepAliveClientMixin {
  final _viewModel = Get.find<FolderViewModel>();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: FocusScope.of(context).unfocus, // 바깥을 누르면 키보드를 내린다.
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            child: Obx(() {
              if (_viewModel.isChatLoading.value) {
                return const LoadingView(message: "대화에 연결하고 있어요");
              }
              final isFailed = _viewModel.isChatFailed.value;
              if (_viewModel.currentMsgList.isEmpty) {
                return _EmptyChatView(folder: widget.folder, isFailed: isFailed);
              }
              return Column(
                children: [
                  if (isFailed) const _FailedBar(),
                  Expanded(child: _MessageList(folder: widget.folder)),
                ],
              );
            }),
          ),
        ),
        const _MessageInput(),
      ],
    );
  }
}

class _EmptyChatView extends StatelessWidget {
  const _EmptyChatView({required this.folder, required this.isFailed});

  final Folder folder;
  final bool isFailed;

  @override
  Widget build(BuildContext context) {
    return Center(
      // 키보드가 올라오면 화면이 좁아진다.
      child: SingleChildScrollView(
        child: isFailed
            ? EmptyView(
                icon: Icons.cloud_off_outlined,
                title: "대화를 불러오지 못했어요",
                message: "네트워크 연결을 확인하고 다시 시도해주세요.",
                action: OutlinedButton(
                  onPressed: Get.find<FolderViewModel>().loadLatestMessages,
                  child: const Text("다시 시도"),
                ),
              )
            : EmptyView(
                icon: Icons.chat_bubble_outline,
                title: "아직 나눈 대화가 없어요",
                message: folder.isDefault
                    ? "나만 보는 폴더예요. 사진에 대해 남기고 싶은 말을 적어 보세요."
                    : "사진에 대해 이야기를 나눠 보세요.",
              ),
      ),
    );
  }
}

// 받아 둔 대화는 보여주면서, 그 뒤의 대화를 받지 못했다고 알린다.
class _FailedBar extends StatelessWidget {
  const _FailedBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PictoColors.errorTint,
      padding: const EdgeInsets.only(left: pagePadding, right: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "새 대화를 불러오지 못했어요",
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          TextButton(
            onPressed: Get.find<FolderViewModel>().loadLatestMessages,
            child: const Text("다시 시도"),
          ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<FolderViewModel>();
    return Stack(
      children: [
        Obx(() {
          // 대화가 화면보다 짧으면 스크롤할 수 없으므로, 목록이 바뀔 때마다 이전 대화가 필요한지 본다.
          WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.checkChatPosition());
          final messages = viewModel.visibleMessages;
          final older = viewModel.olderMessages.value;
          final hasHeader = older == OlderMessages.loading || older == OlderMessages.failed;
          return ListView.builder(
            controller: viewModel.chatScrollController,
            reverse: true,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 12),
            itemCount: messages.length + (hasHeader ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == messages.length) {
                return _OlderMessagesHeader(isFailed: older == OlderMessages.failed);
              }
              final i = messages.length - 1 - index;
              return ChatBubble(
                key: ValueKey(messages[i].chattingId),
                folder: folder,
                message: messages[i],
                previous: i > 0 ? messages[i - 1] : null,
                next: index > 0 ? messages[i + 1] : null,
              );
            },
          );
        }),
        Positioned(
          left: 0,
          right: 0,
          bottom: 8,
          child: Obx(() {
            final count = viewModel.unreadCount.value;
            if (count == 0) return const SizedBox.shrink();
            return Center(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  // 내 말풍선과 겹쳐도 구분되는 색
                  backgroundColor: PictoColors.ink,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13),
                ),
                onPressed: viewModel.scrollToLatest,
                icon: const Icon(Icons.arrow_downward, size: 18),
                label: Text("새 메시지 $count개"),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// 목록 맨 위에서 이전 대화를 받는 중이거나 받지 못했음을 보여준다.
class _OlderMessagesHeader extends StatelessWidget {
  const _OlderMessagesHeader({required this.isFailed});

  final bool isFailed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: isFailed
            ? TextButton(
                onPressed: Get.find<FolderViewModel>().loadOlderMessages,
                child: const Text("이전 대화 다시 불러오기"),
              )
            : const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
      ),
    );
  }
}

class _MessageInput extends StatefulWidget {
  const _MessageInput();

  @override
  State<_MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<_MessageInput> {
  // 서버가 받는 길이
  static const _maxLength = 500;

  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 보낸 메시지는 서버를 거쳐 다시 받을 때 화면에 나온다.
  void _send() {
    if (Get.find<FolderViewModel>().sendChatMsg(_controller.text.trim())) {
      _controller.clear();
    } else {
      showErrorPopup("채팅 서버에 연결되어 있지 않습니다. 잠시 후 다시 보내주세요.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
      borderSide: BorderSide.none,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: PictoColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 8, 12, 8),
          child: ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, value, textField) {
              final length = value.text.trim().length;
              final isTooLong = length > _maxLength;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (length > _maxLength - 50)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      child: Text(
                        isTooLong
                            ? "$_maxLength자까지 보낼 수 있어요 ($length/$_maxLength)"
                            : "$length/$_maxLength",
                        style: textTheme.bodySmall
                            ?.copyWith(color: isTooLong ? PictoColors.error : null),
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 4,
                    children: [
                      // 화면 낭독기가 입력칸을 탭 전체와 하나로 읽지 않게 한다.
                      Expanded(child: Semantics(container: true, child: textField)),
                      IconButton.filled(
                        tooltip: "보내기",
                        style: IconButton.styleFrom(
                          disabledBackgroundColor: PictoColors.surface,
                          disabledForegroundColor: PictoColors.faint,
                        ),
                        onPressed: length == 0 || isTooLong ? null : _send,
                        icon: const Icon(Icons.arrow_upward),
                      ),
                    ],
                  ),
                ],
              );
            },
            child: TextField(
              controller: _controller,
              keyboardType: TextInputType.multiline,
              minLines: 1,
              maxLines: 5,
              style: textTheme.bodyLarge?.copyWith(height: 1.4),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                hintText: "메시지 입력",
                border: border,
                enabledBorder: border,
                focusedBorder: border,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
