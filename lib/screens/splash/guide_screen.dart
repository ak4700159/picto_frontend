import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';

/// 앱을 처음 켰을 때 할 수 있는 일을 소개한다.
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const _pages = [
    _GuidePage(
      title: "지나가는 순간을\n지도에 남겨요",
      message: "찍은 곳에 사진을 올려 두고 지도에서 다시 만나요.",
      image: "guide1.png",
    ),
    _GuidePage(
      title: "동물과 풍경 사진을\n함께 즐겨요",
      message: "다른 사람이 올린 사진도 구경할 수 있어요.",
      image: "guide2.png",
    ),
    _GuidePage(
      title: "친구, 연인과\n폴더를 나눠 써요",
      message: "공유 폴더에 사진을 모으고 이야기도 나눠요.",
      image: "guide4.png",
    ),
    _GuidePage(
      title: "사진을 더 멋지게\n편집해요",
      message: "필요 없는 부분을 지우고 화질도 높일 수 있어요.",
      image: "guide3.png",
    ),
  ];

  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moveTo(int index) {
    _controller.animateToPage(
      index.clamp(0, _pages.length - 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _start() => Get.offNamed('/login');

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          if (!isLast)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PictoColors.subInk,
                minimumSize: const Size(48, 48),
              ),
              onPressed: _start,
              child: const Text("건너뛰기"),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                // 옆 쪽의 큰 그림을 미리 읽어 두어 넘길 때 빈 화면이 보이지 않게 한다.
                allowImplicitScrolling: true,
                onPageChanged: (index) => setState(() => _index = index),
                children: _pages,
              ),
            ),
            _PageDots(count: _pages.length, index: _index, onMove: _moveTo),
            Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isLast ? _start : () => _moveTo(_index + 1),
                  child: Text(isLast ? "시작하기" : "다음"),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidePage extends StatelessWidget {
  const _GuidePage({required this.title, required this.message, required this.image});

  final String title;
  final String message;
  final String image;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 20),
          sliver: SliverList.list(
            children: [
              Text(title, style: textTheme.headlineMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                message,
                style: textTheme.bodyLarge?.copyWith(color: PictoColors.subInk),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        // 그림은 남은 자리를 채운다. 자리가 모자라면 원래 크기로 두고 화면을 스크롤한다.
        SliverFillRemaining(
          hasScrollBody: false,
          child: FittedBox(child: _GuidePicture(image)),
        ),
      ],
    );
  }
}

/// 소개 그림. 파일의 위쪽 1/4에는 글이 적혀 있어 그 아래의 그림만 보여준다.
class _GuidePicture extends StatelessWidget {
  const _GuidePicture(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Align(
        alignment: const Alignment(0, 0.49),
        heightFactor: 0.64,
        child: Image.asset("assets/images/$name", width: 160, height: 348),
      ),
    );
  }
}

/// 쪽 표시점. 가운데를 기준으로 왼쪽을 누르면 이전 쪽, 오른쪽을 누르면 다음 쪽으로 옮긴다.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index, required this.onMove});

  static const double _width = 120;

  final int count;
  final int index;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "$count쪽 중 ${index + 1}쪽",
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => onMove(details.localPosition.dx < _width / 2 ? index - 1 : index + 1),
        child: SizedBox(
          width: _width,
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == index ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == index ? PictoColors.primary : PictoColors.line,
                    borderRadius: PictoRadius.small,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
