import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/screens/bot/chatbot_photo.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/pictory_icon.dart';

/// 대화의 말 하나. 답변의 종류마다 다른 모양으로 보여준다.
class ChatbotBubble extends StatelessWidget {
  const ChatbotBubble({super.key, required this.msg, this.preMsg});

  final ChatbotMsg msg;

  /// 바로 앞의 말. 비교한 두 사진은 답변이 아니라 내 질문에 들어 있다.
  final ChatbotMsg? preMsg;

  @override
  Widget build(BuildContext context) {
    return switch (msg.status) {
      ChatbotStatus.sending => const WaitingBubble(),
      ChatbotStatus.isMe => _MyBubble(msg),
      ChatbotStatus.intro => _TextAnswer(msg),
      ChatbotStatus.analysis => _AnalysisAnswer(msg),
      ChatbotStatus.compare => _CompareAnswer(msg, photos: preMsg?.images ?? const []),
      ChatbotStatus.recommend => _RecommendAnswer(msg),
    };
  }
}

/// 답을 기다리는 동안 보여준다.
class WaitingBubble extends StatelessWidget {
  const WaitingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return _Answer(children: [
      _Bubble(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            Flexible(
              child: Text(
                "답을 쓰고 있어요",
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

class _MyBubble extends StatelessWidget {
  const _MyBubble(this.msg);

  final ChatbotMsg msg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 8,
        children: [
          if (msg.images.isNotEmpty) _PhotoStrip(msg.images),
          _Bubble(
            color: PictoColors.primaryTint,
            isMe: true,
            child: Text(msg.content, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

// 일반 답변. 형식이 어긋난 답변도 글 그대로 보여준다.
class _TextAnswer extends StatelessWidget {
  const _TextAnswer(this.msg);

  final ChatbotMsg msg;

  @override
  Widget build(BuildContext context) {
    final text =
        msg.content.replaceAll('**', '').replaceAll(RegExp(r'^#+ +', multiLine: true), '').trim();
    return _Answer(children: [
      if (msg.images.isNotEmpty) _PhotoStrip(msg.images),
      if (text.isNotEmpty || msg.images.isEmpty)
        _Bubble(
          child: Text(
            text.isEmpty ? "보여줄 답이 없어요. 다르게 물어봐주세요." : text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
    ]);
  }
}

// 사진 분석과 촬영 가이드
class _AnalysisAnswer extends StatelessWidget {
  const _AnalysisAnswer(this.msg);

  final ChatbotMsg msg;

  @override
  Widget build(BuildContext context) {
    final parts = msg.content.split("=== 촬영 가이드라인 ===");
    if (parts.length < 2) return _TextAnswer(msg);
    // 앞의 두 줄은 분석의 제목과 빈 줄이다.
    final body = parts[0].trimRight().split('\n').skip(2).join('\n').trim();
    final analysis = body.isEmpty ? parts[0].trim() : body;
    final guide = parts[1].trim();
    return _Answer(children: [
      if (analysis.isNotEmpty) _Bubble(child: _SectionedText(analysis)),
      if (guide.isNotEmpty)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: PictoColors.primary,
            minimumSize: const Size(64, 48),
          ),
          onPressed: () => showGuidePopup(convertNaturalKorean(guide)),
          icon: const Icon(Icons.photo_camera_outlined, size: 20),
          label: const Text("촬영 가이드 보기"),
        ),
    ]);
  }
}

// 두 사진의 비교. 첫 번째 사진, 두 번째 사진, 결론이 빈 줄로 나뉘어 온다.
class _CompareAnswer extends StatelessWidget {
  const _CompareAnswer(this.msg, {required this.photos});

  final ChatbotMsg msg;
  final List<PhotoData> photos;

  @override
  Widget build(BuildContext context) {
    final blocks = msg.content.trim().split('\n\n');
    if (blocks.length < 3) return _TextAnswer(msg);
    return _Answer(children: [
      _Bubble(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            _CompareSection("첫 번째 사진", photo: photos.firstOrNull, text: _trimBlock(blocks[0])),
            _CompareSection("두 번째 사진",
                photo: photos.elementAtOrNull(1), text: _trimBlock(blocks[1])),
            _CompareSection(
              "비교 결과",
              text: [_trimBlock(blocks[2]), ...blocks.skip(3)].join('\n\n'),
            ),
          ],
        ),
      ),
    ]);
  }

  // 블록의 첫 줄은 제목이다. 제목뿐이면 그대로 보여준다.
  String _trimBlock(String block) {
    final lines = block.trim().split('\n');
    return lines.length == 1 ? lines.first : lines.skip(1).join('\n');
  }
}

class _CompareSection extends StatelessWidget {
  const _CompareSection(this.title, {this.photo, required this.text});

  final String title;
  final PhotoData? photo;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          spacing: 12,
          children: [
            if (photo != null) SizedBox.square(dimension: 64, child: _ChatPhoto(photo!)),
            Expanded(child: Text(title, style: textTheme.titleSmall)),
          ],
        ),
        Text(convertNaturalKorean(text), style: textTheme.bodyMedium),
      ],
    );
  }
}

// 찾아 준 사진. 옆으로 넘기며 본다.
class _RecommendAnswer extends StatelessWidget {
  const _RecommendAnswer(this.msg);

  final ChatbotMsg msg;

  @override
  Widget build(BuildContext context) {
    if (msg.images.isEmpty) return _TextAnswer(msg);
    final textTheme = Theme.of(context).textTheme;
    return _Answer(children: [
      _Bubble(
        child: Text("사진 ${msg.images.length}장을 찾았어요", style: textTheme.bodyMedium),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final photo in msg.images)
              SizedBox(
                width: 220,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    SizedBox.square(dimension: 220, child: _ChatPhoto(photo)),
                    if (photo.content?.trim() case final content? when content.isNotEmpty)
                      Text(
                        content,
                        style: textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

// 픽토리가 한 말의 공통 모양
class _Answer extends StatelessWidget {
  const _Answer({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: PictoColors.surface,
          child: const PictoryIcon(size: 22, selected: true, color: PictoColors.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text("픽토리", style: Theme.of(context).textTheme.labelMedium),
              ...children,
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({this.color = PictoColors.surface, this.isMe = false, required this.child});

  final Color color;
  final bool isMe;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 말한 사람 쪽의 위 모서리만 각지게 둔다.
    const corner = Radius.circular(4);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: isMe
            ? PictoRadius.large.copyWith(topRight: corner)
            : PictoRadius.large.copyWith(topLeft: corner),
      ),
      child: child,
    );
  }
}

// 빈 줄로 나뉜 글. 아래에 본문이 이어지는 첫 줄은 소제목으로 굵게 보여준다.
class _SectionedText extends StatelessWidget {
  const _SectionedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lines = convertNaturalKorean(text).split('\n').map((line) => line.trim()).toList();
    bool isBlank(int i) => i < 0 || i >= lines.length || lines[i].isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, line) in lines.indexed)
          if (line.isEmpty)
            const SizedBox(height: 12)
          else
            Text(
              line,
              style: isBlank(i - 1) && !isBlank(i + 1)
                  ? textTheme.titleSmall?.copyWith(height: 1.8)
                  : textTheme.bodyMedium,
            ),
      ],
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip(this.photos);

  final List<PhotoData> photos;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final photo in photos) SizedBox.square(dimension: 132, child: _ChatPhoto(photo)),
        ],
      ),
    );
  }
}

// 대화에 나온 사진. 누르면 크게 본다.
class _ChatPhoto extends StatelessWidget {
  const _ChatPhoto(this.photo);

  final PhotoData photo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "사진 크게 보기",
      child: Stack(
        fit: StackFit.expand,
        children: [
          ChatbotPhoto(data: photo.data),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: PictoRadius.medium,
              onTap: () => Get.find<ChatbotViewModel>().openChatPhoto(photo),
            ),
          ),
        ],
      ),
    );
  }
}
