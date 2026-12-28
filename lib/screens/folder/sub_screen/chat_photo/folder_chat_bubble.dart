import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

/// 메시지 하나. 앞뒤 메시지를 보고 날짜, 보낸 사람, 시각을 한 번씩만 보여준다.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message, this.previous, this.next});

  final ChatMsg message;
  final ChatMsg? previous;
  final ChatMsg? next;

  static const _avatarSize = 36.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isMine = message.userId == UserManagerApi().ownerId;
    final sentAt = _sentAt(message);
    final startsDay = previous == null || !DateUtils.isSameDay(_sentAt(previous!), sentAt);
    final startsGroup = startsDay || previous!.userId != message.userId;
    // 같은 분에 이어서 보낸 메시지는 마지막에만 시각을 적는다.
    final showsTime = next?.userId != message.userId ||
        !DateUtils.isSameDay(_sentAt(next!), sentAt) ||
        _formatTime(_sentAt(next!)) != _formatTime(sentAt);

    final bubble = Flexible(
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isMine ? PictoColors.primary : PictoColors.surface,
          borderRadius: BorderRadius.circular(18).copyWith(
            topLeft: startsGroup && !isMine ? const Radius.circular(4) : null,
            topRight: startsGroup && isMine ? const Radius.circular(4) : null,
          ),
        ),
        child: Text(
          message.content,
          style: textTheme.bodyLarge?.copyWith(
            height: 1.4,
            color: isMine ? Colors.white : null,
          ),
        ),
      ),
    );
    final time = Text(_formatTime(sentAt), style: textTheme.labelSmall);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (startsDay) _DateDivider(date: sentAt),
        SizedBox(height: startsDay ? 0 : (startsGroup ? 16 : 4)),
        if (isMine)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [if (showsTime) time, bubble],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (startsGroup)
                UserAvatar(
                  userId: message.userId,
                  photoId: Get.find<FolderViewModel>()
                      .currentFolder
                      .value
                      ?.getUser(message.userId)
                      ?.profilePhotoId,
                  size: _avatarSize,
                )
              else
                const SizedBox(width: _avatarSize),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    if (startsGroup) Text(message.accountName, style: textTheme.labelMedium),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 6,
                      children: [bubble, if (showsTime) time],
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  static DateTime _sentAt(ChatMsg message) =>
      DateTime.fromMillisecondsSinceEpoch(message.sendDatetime);

  static String _formatTime(DateTime date) => DateFormat.jm('ko').format(date);
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        spacing: 12,
        children: [
          const Expanded(child: Divider()),
          Text(
            DateFormat.yMMMMEEEEd('ko').format(date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}
