import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/icon/picto_icons.dart';
import 'package:picto_frontend/screens/bot/chatbot_rooms_screen.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_screen.dart';
import 'package:picto_frontend/screens/folder/folder_list_screen.dart';
import 'package:picto_frontend/screens/main_frame_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_screen.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/pictory_icon.dart';

/// 화면 아래 메뉴의 높이. 메뉴 뒤까지 이어지는 화면은 이만큼 아래를 비운다.
const double bottomBarHeight = 64;

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<MapViewModel>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        showConfirmDialog(
          title: "앱을 종료할까요?",
          confirmText: "종료",
          onConfirm: SystemNavigator.pop,
        );
      },
      child: Obx(() {
        final index = viewModel.navigationBarCurrentIndex.value;
        final onMap = index == MapViewModel.mapIndex;
        return Scaffold(
          extendBody: true,
          resizeToAvoidBottomInset: false,
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          floatingActionButton: FloatingActionButton(
            heroTag: "map",
            tooltip: onMap ? "현재 위치로 이동" : "지도",
            backgroundColor: onMap ? PictoColors.primary : Colors.white,
            foregroundColor: onMap ? Colors.white : PictoColors.faint,
            onPressed: () => onMap
                ? Get.find<GoogleMapViewModel>().moveCurrentPos()
                : viewModel.changeNavigationBarIndex(MapViewModel.mapIndex),
            child: Icon(onMap ? Icons.my_location : Icons.location_on, size: 28),
          ),
          bottomNavigationBar: BottomAppBar(
            height: bottomBarHeight,
            padding: EdgeInsets.zero,
            color: Colors.white,
            elevation: 12,
            shadowColor: PictoColors.ink,
            notchMargin: 6,
            shape: const CircularNotchedRectangle(),
            child: Row(
              children: [
                _BottomBarItem(
                  label: "픽토리",
                  icon: PictoryIcon(selected: index == 0),
                  selected: index == 0,
                  onTap: () => viewModel.changeNavigationBarIndex(0),
                ),
                _BottomBarItem(
                  label: "사진 편집",
                  icon: const Icon(PictoIcons.edit, size: 24),
                  selected: index == MapViewModel.comfyuiIndex,
                  onTap: () => viewModel.changeNavigationBarIndex(MapViewModel.comfyuiIndex),
                ),
                // 가운데 지도 버튼 자리
                const Spacer(),
                _BottomBarItem(
                  label: "폴더",
                  icon: Icon(index == 3 ? Icons.folder : Icons.folder_outlined, size: 26),
                  selected: index == 3,
                  onTap: () => viewModel.changeNavigationBarIndex(3),
                ),
                _BottomBarItem(
                  label: "프로필",
                  icon: Icon(index == 4 ? Icons.person : Icons.person_outline, size: 26),
                  selected: index == 4,
                  onTap: () => viewModel.changeNavigationBarIndex(4),
                ),
              ],
            ),
          ),
          body: SafeArea(top: false, bottom: false, child: _getMainFrame(index)),
        );
      }),
    );
  }

  Widget _getMainFrame(int index) {
    return switch (index) {
      0 => ChatbotListScreen(),
      MapViewModel.comfyuiIndex => ComfyuiScreen(),
      MapViewModel.mapIndex => const CustomGoogleMap(),
      3 => const FolderListScreen(),
      _ => ProfileScreen(),
    };
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PictoColors.primary : PictoColors.subInk;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkResponse(
          onTap: onTap,
          radius: 40,
          splashColor: PictoColors.primaryTint,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              SizedBox(
                height: 28,
                child: Center(
                  child: IconTheme.merge(data: IconThemeData(color: color), child: icon),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                // 글자를 크게 해도 메뉴의 높이를 넘지 않게 한다.
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
