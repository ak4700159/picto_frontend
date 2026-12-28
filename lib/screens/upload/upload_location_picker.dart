import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/upload/upload_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/address_text.dart';

/// 사진을 올릴 위치를 고른다. 현재 위치와 저장한 위치를 옆으로 늘어놓는다.
class UploadLocationPicker extends StatefulWidget {
  const UploadLocationPicker({super.key});

  @override
  State<UploadLocationPicker> createState() => _UploadLocationPickerState();
}

class _UploadLocationPickerState extends State<UploadLocationPicker> {
  final _uploadViewModel = Get.find<UploadViewModel>();
  final _currentPosition = Get.find<GoogleMapViewModel>().currentPosition;
  late Future<void> _loading = _uploadViewModel.loadFrames();
  final _scrollController = ScrollController();

  // 고른 위치를 삭제하거나 사진을 올리면 현재 위치로 돌아가므로, 맨 앞의 현재 위치를 다시 보여준다.
  late final Worker _selectionWorker;

  @override
  void initState() {
    super.initState();
    _selectionWorker = ever(_uploadViewModel.selectedFrame, (frame) {
      if (frame != null || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _selectionWorker.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _confirmRemove(Photo frame) {
    showConfirmDialog(
      title: "저장한 위치를 삭제할까요?",
      message: frame.location,
      confirmText: "삭제",
      destructive: true,
      onConfirm: () => _uploadViewModel.removeFrame(frame.photoId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: pagePadding),
          child: IntrinsicHeight(
            child: Obx(() {
              final selected = _uploadViewModel.selectedFrame.value;
              final position = _currentPosition.value;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  _LocationCard(
                    icon: Icons.my_location,
                    name: "현재 위치",
                    selected: selected == null,
                    onTap: () => _uploadViewModel.selectedFrame.value = null,
                    // 조금 움직일 때마다 주소를 다시 묻지 않고, 위치를 처음 찾았을 때만 새로 묻는다.
                    address: AddressText(
                      key: ValueKey(position == null),
                      position: position,
                      style: textTheme.bodyMedium!,
                    ),
                  ),
                  for (final frame in _uploadViewModel.frames)
                    _LocationCard(
                      icon: Icons.bookmark_outline,
                      name: "저장한 위치",
                      selected: selected == frame,
                      onTap: () => _uploadViewModel.selectedFrame.value = frame,
                      onRemove: () => _confirmRemove(frame),
                      address: Text(frame.location, style: textTheme.bodyMedium),
                      savedAt: frame.updateDatetime,
                    ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        FutureBuilder(
          future: _loading,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LocationNote("저장한 위치를 불러오고 있어요.");
            }
            if (snapshot.hasError) {
              return _LocationNote(
                "저장한 위치를 불러오지 못했어요.",
                onRetry: () => setState(() => _loading = _uploadViewModel.loadFrames()),
              );
            }
            return Obx(
              () => _LocationNote(
                _uploadViewModel.frames.isEmpty
                    ? "지도에서 위치를 저장해 두면 나중에 그곳에 사진을 올릴 수 있어요."
                    : "저장한 위치는 사진을 올리고 나면 목록에서 사라져요.",
              ),
            );
          },
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.icon,
    required this.name,
    required this.address,
    this.savedAt,
    required this.selected,
    required this.onTap,
    this.onRemove,
  });

  final IconData icon;
  final String name;
  final Widget address;
  final int? savedAt;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = selected ? PictoColors.primary : PictoColors.subInk;
    final savedAt = this.savedAt;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? PictoColors.primaryTint : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: PictoRadius.medium,
          side: BorderSide(color: selected ? PictoColors.primary : PictoColors.line, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // 삭제 버튼이 없는 카드도 높이를 맞춘다.
                    const SizedBox(width: 14, height: 48),
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        name,
                        style: textTheme.labelMedium?.copyWith(color: color),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onRemove != null)
                      IconButton(
                        tooltip: "저장한 위치 삭제",
                        icon: const Icon(Icons.close, size: 18, color: PictoColors.subInk),
                        onPressed: onRemove,
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      address,
                      if (savedAt != null)
                        Text(
                          DateFormat("M월 d일 HH:mm")
                              .format(DateTime.fromMillisecondsSinceEpoch(savedAt)),
                          style: textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 저장한 위치에 관한 한 줄 안내
class _LocationNote extends StatelessWidget {
  const _LocationNote(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      child: Row(
        children: [
          Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text("다시 시도")),
        ],
      ),
    );
  }
}
