import 'package:flutter/material.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/screens/comfyui/edit_tab.dart';
import 'package:picto_frontend/theme.dart';

/// 사진 편집: 화질 높이기와 지우기
class ComfyuiScreen extends StatelessWidget {
  const ComfyuiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          titleSpacing: pagePadding,
          title: const Text("사진 편집"),
          bottom: const TabBar(tabs: [Tab(text: "화질 높이기"), Tab(text: "지우기")]),
        ),
        body: const TabBarView(
          // 결과 사진을 좌우로 밀어 비교하므로 탭은 눌러서만 바꾼다.
          physics: NeverScrollableScrollPhysics(),
          children: [
            EditTab(
              type: ComfyuiPhotoType.upscaling,
              description: "작거나 흐린 사진을 크고 또렷하게 만들어요.",
              actionText: "화질 높이기",
              progressText: "화질을 높이고 있어요",
              duration: "1~2분",
            ),
            EditTab(
              type: ComfyuiPhotoType.removing,
              description: "사진에 함께 찍힌 사람이나 물건을 지워요.",
              actionText: "지우기",
              progressText: "사진에서 지우고 있어요",
              duration: "5~6분",
            ),
          ],
        ),
      ),
    );
  }
}
