import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 내 사진 중에서 대표 사진을 고르는 창
void showProfilePhotoSheet() {
  showPictoSheet(
    title: "대표 사진 고르기",
    expand: true,
    builder: (context) => const _ProfilePhotoPicker(),
  );
}

class _ProfilePhotoPicker extends StatefulWidget {
  const _ProfilePhotoPicker();

  @override
  State<_ProfilePhotoPicker> createState() => _ProfilePhotoPickerState();
}

class _ProfilePhotoPickerState extends State<_ProfilePhotoPicker> {
  final _profileViewModel = Get.find<ProfileViewModel>();
  final Future<List<Photo>> _photos = Get.find<FolderViewModel>().getMyPhotos();
  late int? _selectedId = _profileViewModel.profilePhotoId.value;
  bool _sending = false;

  Future<void> _apply() async {
    setState(() => _sending = true);
    final isCurrent = AuthSession().watchLogin();
    try {
      await _profileViewModel.changeProfilePhoto(_selectedId!);
      if (mounted) closeScreen(context);
      if (isCurrent()) showMsgPopup("대표 사진을 바꿨습니다.");
    } on DioException catch (e) {
      if (mounted) setState(() => _sending = false);
      if (isCurrent()) showErrorPopup(errorMessage(e, "대표 사진을 바꾸지 못했습니다."));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _photos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
        final photos = snapshot.data;
        if (photos == null) {
          return const EmptyView(
            icon: Icons.cloud_off_outlined,
            title: "사진을 불러오지 못했어요",
            message: "잠시 후 다시 시도해주세요.",
          );
        }
        if (photos.isEmpty) {
          return const EmptyView(
            icon: Icons.add_photo_alternate_outlined,
            title: "아직 올린 사진이 없어요",
            message: "지도에 사진을 올리면 대표 사진으로 고를 수 있어요.",
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: photos.length,
                itemBuilder: (context, index) {
                  final photo = photos[index];
                  return _SelectablePhoto(
                    photo: photo,
                    selected: photo.photoId == _selectedId,
                    onTap: () => setState(() => _selectedId = photo.photoId),
                  );
                },
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 16),
              child: LoadingButton(
                label: "적용",
                loading: _sending,
                onPressed:
                    _selectedId == null || _selectedId == _profileViewModel.profilePhotoId.value
                        ? null
                        : _apply,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SelectablePhoto extends StatelessWidget {
  const _SelectablePhoto({required this.photo, required this.selected, required this.onTap});

  final Photo photo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: photo.location,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PhotoThumbnail(photoId: photo.photoId, onTap: onTap),
          if (selected) const IgnorePointer(child: _SelectedMark()),
        ],
      ),
    );
  }
}

class _SelectedMark extends StatelessWidget {
  const _SelectedMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.topRight,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: PictoRadius.medium,
        border: Border.all(color: PictoColors.primary, width: 3),
      ),
      child: const CircleAvatar(
        radius: 12,
        backgroundColor: PictoColors.primary,
        child: Icon(Icons.check, size: 16, color: Colors.white),
      ),
    );
  }
}
