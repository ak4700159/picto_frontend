import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/chatbot_room.dart';
import 'package:picto_frontend/screens/bot/chatbot_photo.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/pictory_icon.dart';

/// 방 목록의 한 줄. 첫 질문을 제목으로 쓴다.
class ChatbotRoomTile extends StatelessWidget {
  const ChatbotRoomTile({super.key, required this.room});

  final ChatbotRoom room;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final question = room.messages.firstWhereOrNull((msg) => msg.isMe);
    return Obx(() {
      final deleting = viewModel.isDelete.value;
      return InkWell(
        onTap: () => deleting ? _confirmDelete(viewModel) : viewModel.openRoom(room),
        onLongPress: viewModel.isDelete.toggle,
        child: Padding(
          padding: EdgeInsets.fromLTRB(pagePadding, 12, deleting ? 8 : pagePadding, 12),
          child: Row(
            spacing: 12,
            children: [
              // 대화에서 처음 나온 사진. 없으면 픽토리 그림
              SizedBox.square(
                dimension: 52,
                child: ChatbotPhoto(
                  data: room.messages.expand((msg) => msg.images).firstOrNull?.data,
                  placeholder:
                      const PictoryIcon(size: 28, selected: true, color: PictoColors.primary),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            _oneLine(room.listName ?? question?.content ?? "새 대화"),
                            style: textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(_dateText(room.lastDatetime), style: textTheme.bodySmall),
                      ],
                    ),
                    _LastMessage(room: room, waiting: viewModel.waitingRoom.value == room),
                  ],
                ),
              ),
              if (deleting)
                IconButton(
                  tooltip: "이 대화 삭제",
                  color: PictoColors.error,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(viewModel),
                ),
            ],
          ),
        ),
      );
    });
  }

  void _confirmDelete(ChatbotViewModel viewModel) {
    showConfirmDialog(
      title: "대화를 삭제할까요?",
      message: "말과 사진이 모두 사라지며 되돌릴 수 없어요.",
      confirmText: "삭제",
      destructive: true,
      onConfirm: () => viewModel.removeRoom(room),
    );
  }

  // 오늘이면 시각을, 아니면 날짜를 보여준다. 연도는 목록의 구역 제목에 있다.
  static String _dateText(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    if (DateUtils.isSameDay(date, DateTime.now())) {
      return "${date.hour}:${date.minute.toString().padLeft(2, '0')}";
    }
    return "${date.month}월 ${date.day}일";
  }
}

String _oneLine(String text) =>
    text.replaceAll(RegExp(r'[*#=]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

class _LastMessage extends StatelessWidget {
  const _LastMessage({required this.room, required this.waiting});

  final ChatbotRoom room;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final failed = room.isUnanswered && !waiting;
    final style = Theme.of(context).textTheme.bodySmall;
    return Text(
      waiting
          ? "답을 쓰고 있어요"
          : failed
              ? "답을 받지 못했어요"
              : room.isNew
                  ? "아직 나눈 대화가 없어요"
                  : _summary(room.messages.last),
      style: failed ? style?.copyWith(color: PictoColors.error) : style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  String _summary(ChatbotMsg msg) => msg.status == ChatbotStatus.recommend && msg.images.isNotEmpty
      ? "사진 ${msg.images.length}장을 찾았어요"
      : _oneLine(msg.content);
}
