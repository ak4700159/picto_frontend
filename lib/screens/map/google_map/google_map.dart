import 'package:custom_info_window/custom_info_window.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:picto_frontend/screens/location_bottom_sheet.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/selection_bar.dart';
import 'package:picto_frontend/theme.dart';

class CustomGoogleMap extends StatefulWidget {
  const CustomGoogleMap({super.key});

  @override
  State<CustomGoogleMap> createState() => _CustomGoogleMapState();
}

class _CustomGoogleMapState extends State<CustomGoogleMap> {
  final _viewModel = Get.find<GoogleMapViewModel>();

  @override
  void dispose() {
    _viewModel.onMapClosed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 화면 아래 메뉴의 높이까지 들어 있다.
    final safeArea = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Obx(
          () => GoogleMap(
            // 구글 로고가 가려지지 않고, 현재 위치가 보이는 곳의 가운데에 오게 한다.
            padding: EdgeInsets.only(top: safeArea.top, bottom: safeArea.bottom),
            zoomControlsEnabled: false,
            compassEnabled: false,
            tiltGesturesEnabled: false,
            buildingsEnabled: false,
            minMaxZoomPreference: const MinMaxZoomPreference(2, 20),
            style: _viewModel.mapStyle,
            initialCameraPosition: _viewModel.currentCameraPos,
            onMapCreated: _viewModel.onMapCreated,
            onCameraMove: _viewModel.onCameraMove,
            onCameraIdle: _viewModel.onCameraIdle,
            onTap: (_) => _viewModel.hideInfoWindow(),
            markers: Set<Marker>.of(_viewModel.currentMarkers),
            // 내 주변 사진을 보여주는 범위
            circles: {
              if (_viewModel.currentPosition.value case final position?)
                Circle(
                  circleId: const CircleId("user_area"),
                  center: position,
                  radius: GoogleMapViewModel.aroundRadius,
                  fillColor: Colors.transparent,
                  strokeColor: PictoColors.primary,
                  strokeWidth: 1,
                ),
            },
          ),
        ),
        // 마커를 누르면 그 위에 뜨는 작은 창. 마커를 피할 높이는 창마다 다르므로 창이 스스로 비운다.
        CustomInfoWindow(
          controller: _viewModel.customInfoWindowController,
          width: 240,
          height: 200,
          offset: 0,
        ),
        const Align(alignment: Alignment.topCenter, child: SelectionBar()),
        // 아래 메뉴에서 튀어나온 가운데 버튼보다 위에 둔다.
        Positioned(right: 16, bottom: safeArea.bottom + 40, child: const _MapButtons()),
      ],
    );
  }
}

class _MapButtons extends StatelessWidget {
  const _MapButtons();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<GoogleMapViewModel>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Obx(
          () => _RoundButton(
            tooltip: "새로고침",
            onPressed: viewModel.isLoading ? null : viewModel.refreshMap,
            child: viewModel.isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.refresh),
          ),
        ),
        _RoundButton(
          tooltip: "캘린더",
          onPressed: () => Get.toNamed('/calendar'),
          child: const Icon(Icons.calendar_month_outlined),
        ),
        const _AddButton(),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.tooltip, required this.onPressed, required this.child});

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: FloatingActionButton(
        heroTag: null,
        tooltip: tooltip,
        backgroundColor: Colors.white,
        foregroundColor: PictoColors.ink,
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PictoColors.primary,
      elevation: 2,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: SizedBox.square(
        dimension: 56,
        child: PopupMenuButton<void>(
          tooltip: "사진 올리기와 위치 저장",
          // 메뉴가 버튼을 가리지 않게 위로 올린다.
          offset: const Offset(0, -124),
          icon: const Icon(Icons.add, color: Colors.white, size: 28),
          itemBuilder: (context) => [
            PopupMenuItem(
              onTap: () => Get.toNamed('/upload'),
              child: const _MenuLabel(icon: Icons.add_photo_alternate_outlined, label: "사진 올리기"),
            ),
            const PopupMenuItem(
              onTap: showLocationBottomSheet,
              child: _MenuLabel(icon: Icons.add_location_alt_outlined, label: "이 위치 저장"),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(spacing: 12, children: [Icon(icon, size: 22), Text(label)]);
  }
}
