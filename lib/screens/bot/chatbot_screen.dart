import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/bot/chatbot_bubble.dart';
import 'package:picto_frontend/screens/bot/chatbot_input_bar.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/theme.dart';

class ChatbotScreen extends StatelessWidget {
  const ChatbotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // 입력칸 밖을 누르면 키보드를 내린다.
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text("픽토리")),
        body: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              const Expanded(child: _Conversation()),
              // 낮은 화면에서 사진을 붙이고 키보드를 올려도 보내기 버튼까지 보이게 한다.
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: constraints.maxHeight),
                child: const SingleChildScrollView(reverse: true, child: ChatbotInputBar()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Conversation extends StatelessWidget {
  const _Conversation();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    return Obx(() {
      final room = viewModel.currentRoom.value;
      if (room == null) return const SizedBox.shrink();
      final messages = room.messages;
      final waitingRoom = viewModel.waitingRoom.value;
      // 마지막 말 아래에 이어지는 것
      final Widget? tail = waitingRoom == room
          ? const WaitingBubble()
          : room.isUnanswered
              ? _Unanswered(
                  reason: viewModel.failure.value,
                  onRetry: waitingRoom == null ? viewModel.retry : null,
                )
              // 사진을 붙이면 그 사진에 맞는 질문이 입력칸 위에 나온다.
              : room.isNew && viewModel.attachments.isEmpty
                  ? _StarterPrompts(enabled: waitingRoom == null)
                  : null;
      // 거꾸로 쌓아 키보드가 올라오거나 답이 와도 마지막 말이 보이게 한다.
      return Align(
        alignment: Alignment.topCenter,
        child: ListView.separated(
          controller: viewModel.chatScrollController,
          reverse: true,
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 16),
          itemCount: messages.length + (tail == null ? 0 : 1),
          separatorBuilder: (_, __) => const SizedBox(height: 20),
          itemBuilder: (context, index) {
            final i = messages.length - (tail == null ? 1 : 0) - index;
            if (i == messages.length) return tail!;
            return ChatbotBubble(msg: messages[i], preMsg: i > 0 ? messages[i - 1] : null);
          },
        ),
      );
    });
  }
}

// 답을 받지 못한 질문 아래에 이유와 다시 보내는 버튼을 보여준다.
class _Unanswered extends StatelessWidget {
  const _Unanswered({required this.reason, required this.onRetry});

  final String? reason;

  /// 다른 방에서 답을 기다리는 동안에는 null이다.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        color: PictoColors.errorTint,
        borderRadius: PictoRadius.medium,
      ),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Icons.error_outline, size: 20, color: PictoColors.error),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("답을 받지 못했어요", style: textTheme.titleSmall),
                if (reason != null) Text(reason!, style: textTheme.bodySmall),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: PictoColors.error,
              minimumSize: const Size(48, 48),
            ),
            onPressed: onRetry,
            child: const Text("다시 시도"),
          ),
        ],
      ),
    );
  }
}

// 새 대화에서 보여주는 질문의 예. 사진이 필요한 질문은 사진부터 고른다.
class _StarterPrompts extends StatelessWidget {
  const _StarterPrompts({required this.enabled});

  final bool enabled;

  // 질문과 함께 보낼 사진의 수. 칩의 글은 한 줄만 보이므로 질문을 짧게 쓴다.
  static const _prompts = {
    "이 사진을 평가해줘": 1,
    "두 사진을 비교해줘": 2,
    "이 사진과 비슷한 사진을 찾아줘": 1,
    "이 근처에서 찍은 사진을 찾아줘": 0,
    "야경을 잘 찍는 방법을 알려줘": 0,
  };

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    return Padding(
      // 말풍선과 왼쪽 끝을 맞춘다.
      padding: const EdgeInsets.only(left: 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text("이렇게 물어보세요", style: Theme.of(context).textTheme.labelMedium),
          for (final MapEntry(key: prompt, value: count) in _prompts.entries)
            ActionChip(
              avatar: count == 0
                  ? null
                  : const Icon(Icons.add_photo_alternate_outlined, color: PictoColors.primary),
              label: Text(prompt),
              onPressed: !enabled
                  ? null
                  : count == 0
                      ? () => viewModel.sendMsg(prompt)
                      : () => viewModel.attachPhotos(prompt: prompt, count: count),
            ),
        ],
      ),
    );
  }
}
