import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/bot/chatbot_photo.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/theme.dart';

/// 대화 화면 아래의 입력칸. 사진을 두 장까지 붙일 수 있다.
class ChatbotInputBar extends StatelessWidget {
  const ChatbotInputBar({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: PictoColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Obx(() {
            final count = viewModel.attachments.length;
            final waiting = viewModel.waitingRoom.value != null;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (count > 0) _Attachments(photos: viewModel.attachments.toList()),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: count < ChatbotViewModel.maxPhotos
                          ? "사진 붙이기"
                          : "사진은 ${ChatbotViewModel.maxPhotos}장까지 붙일 수 있어요",
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      onPressed: count < ChatbotViewModel.maxPhotos ? viewModel.attachPhotos : null,
                    ),
                    Expanded(
                      child: TextField(
                        controller: viewModel.textEditorController,
                        minLines: 1,
                        maxLines: 5,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          hintText: waiting
                              ? "답이 오면 이어서 물어보세요"
                              : count > 0
                                  ? "사진에 대해 물어보세요"
                                  : "픽토리에게 물어보세요",
                          hintMaxLines: 1,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ValueListenableBuilder(
                      valueListenable: viewModel.textEditorController,
                      builder: (context, value, _) => IconButton.filled(
                        tooltip: "보내기",
                        icon: const Icon(Icons.send, size: 20),
                        onPressed: waiting || value.text.trim().isEmpty
                            ? null
                            : () => viewModel.sendMsg(value.text),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

// 붙여 둔 사진과, 그 사진으로 바로 물어볼 수 있는 질문
class _Attachments extends StatelessWidget {
  const _Attachments({required this.photos});

  final List<PhotoData> photos;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 80,
            // 길게 눌러 끌면 순서가 바뀐다. 비교할 때 앞의 사진이 첫 번째 사진이 된다.
            child: ReorderableListView.builder(
              scrollDirection: Axis.horizontal,
              buildDefaultDragHandles: false,
              onReorder: viewModel.reorderAttachments,
              itemCount: photos.length,
              itemBuilder: (context, index) => ReorderableDelayedDragStartListener(
                key: ObjectKey(photos[index]),
                index: index,
                child: _Attachment(
                  photo: photos[index],
                  onRemove: () => viewModel.attachments.remove(photos[index]),
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: viewModel.textEditorController,
            builder: (context, value, _) {
              if (value.text.isNotEmpty || viewModel.waitingRoom.value != null) {
                return const SizedBox.shrink();
              }
              return Wrap(
                spacing: 8,
                children: [
                  for (final prompt in photos.length == 1
                      ? const ["이 사진을 평가해줘", "이 사진과 비슷한 사진을 찾아줘"]
                      : const ["두 사진을 비교해줘"])
                    ActionChip(
                      label: Text(prompt),
                      onPressed: () => viewModel.sendMsg(prompt),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Attachment extends StatelessWidget {
  const _Attachment({required this.photo, required this.onRemove});

  final PhotoData photo;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox.square(
        dimension: 80,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ChatbotPhoto(data: photo.data),
            // 동그라미는 작게 보이지만 누르는 자리는 넓게 둔다.
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: "사진 빼기",
                padding: const EdgeInsets.all(4),
                alignment: Alignment.topRight,
                onPressed: onRemove,
                icon: const CircleAvatar(
                  radius: 11,
                  backgroundColor: PictoColors.ink,
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
