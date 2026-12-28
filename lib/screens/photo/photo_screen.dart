import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/models/photo_tag.dart';
import 'package:picto_frontend/models/user.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/folder/sub_screen/folder_selection_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/like_button.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

/// 사진 상세 화면. openPhoto()로 연다.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final Photo _photo = Get.arguments["photo"];
  late final bool _isMine = _photo.userId == UserManagerApi().ownerId;

  // 밝은 사진 위에서도 버튼이 보이게 뒤에 어두운 색을 깐다.
  static final _buttonStyle = IconButton.styleFrom(
    backgroundColor: Colors.black54,
    foregroundColor: Colors.white,
    disabledBackgroundColor: Colors.black54,
    disabledForegroundColor: Colors.white38,
  );

  // 사진을 누르면 가려진 곳까지 볼 수 있도록 버튼과 설명을 숨긴다.
  bool _showsInfo = true;
  bool _deleting = false;

  // 사진을 삭제하고 열려 있는 모든 화면에서 뺀다.
  Future<void> _deletePhoto() async {
    setState(() => _deleting = true);
    final isCurrent = AuthSession().watchLogin();
    try {
      await PhotoStoreApi().deletePhoto(_photo.photoId);
    } on DioException catch (e) {
      if (mounted) setState(() => _deleting = false);
      if (isCurrent()) showErrorPopup(errorMessage(e, "사진을 삭제하지 못했습니다."));
      return;
    }
    Get.find<FolderViewModel>().removePhoto(_photo.photoId);
    Get.find<GoogleMapViewModel>().removePhoto(_photo.photoId);
    Get.find<CalendarViewModel>().removePhoto(_photo.photoId);
    Get.find<ProfileViewModel>().removePhoto(_photo.photoId);
    if (mounted) closeScreen(context);
    if (isCurrent()) showMsgPopup("사진을 삭제했습니다.");
  }

  void _confirmDelete() {
    showConfirmDialog(
      title: "사진을 삭제할까요?",
      message: "지도와 모든 폴더에서 사라지며 되돌릴 수 없어요.",
      confirmText: "삭제",
      destructive: true,
      onConfirm: _deletePhoto,
    );
  }

  void _selectFolders() {
    Get.find<FolderSelectionViewModel>().selectedFolderIds.clear();
    Get.toNamed('/folder/select', arguments: {"photoId": _photo.photoId});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: _showsInfo
          ? AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              systemOverlayStyle: SystemUiOverlayStyle.light,
              leading: BackButton(style: _buttonStyle),
              flexibleSpace: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
                child: SizedBox.expand(),
              ),
              actions: [
                // 다른 사람의 사진은 서버가 폴더에 담거나 삭제하지 못하게 한다.
                if (_isMine)
                  _PhotoMenu(
                    style: _buttonStyle,
                    enabled: !_deleting,
                    onSaveToFolder: _selectFolders,
                    onDelete: _confirmDelete,
                  ),
                const SizedBox(width: 4),
              ],
            )
          : null,
      body: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showsInfo = !_showsInfo),
                child: _ZoomablePhoto(photoId: _photo.photoId),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              // 다시 나타날 때 좋아요와 올린 사람을 또 받지 않도록 없애지 않고 가린다.
              child: Visibility(
                visible: _showsInfo,
                maintainState: true,
                child: _PhotoInfo(photo: _photo, isMine: _isMine),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoMenu extends StatelessWidget {
  const _PhotoMenu({
    required this.style,
    required this.enabled,
    required this.onSaveToFolder,
    required this.onDelete,
  });

  final ButtonStyle style;
  final bool enabled;
  final VoidCallback onSaveToFolder;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodyMedium;
    return PopupMenuButton<void>(
      tooltip: "메뉴",
      style: style,
      enabled: enabled,
      icon: const Icon(Icons.more_vert),
      itemBuilder: (context) => [
        PopupMenuItem(
          onTap: onSaveToFolder,
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.create_new_folder_outlined, size: 20, color: PictoColors.ink),
              Text("폴더에 담기", style: textStyle),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: onDelete,
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.delete_outline, size: 20, color: PictoColors.error),
              Text("사진 삭제", style: textStyle?.copyWith(color: PictoColors.error)),
            ],
          ),
        ),
      ],
    );
  }
}

// 두 손가락으로 확대할 수 있는 사진. 원본을 받는 동안에는 목록에서 받아 둔 작은 사진을 보여준다.
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({required this.photoId});

  final int photoId;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  late Uint8List? _image = _findCached();
  bool _loading = true;
  bool _failed = false;

  Uint8List? _findCached() {
    for (final size in PhotoSize.values.reversed) {
      final image = PhotoStoreApi().cachedPhoto(photoId: widget.photoId, size: size);
      if (image != null) return image;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final original =
        await PhotoStoreApi().downloadPhoto(photoId: widget.photoId, size: PhotoSize.original);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = original == null;
      _image = original ?? _image;
    });
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (image != null)
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Image.memory(
              image,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.contain,
              // 작은 사진에서 원본으로 바뀔 때 깜빡이지 않게 한다.
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => const SizedBox.expand(),
            ),
          ),
        if (_loading)
          const Center(
            child: SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
            ),
          ),
        if (_failed)
          Center(
            child: _LoadFailure(
              message: image == null ? "사진을 불러오지 못했어요" : "선명한 사진을 불러오지 못했어요",
              onRetry: _retry,
            ),
          ),
      ],
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      decoration: const BoxDecoration(color: Colors.black54, borderRadius: PictoRadius.large),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const Icon(Icons.image_not_supported_outlined, color: Colors.white70, size: 32),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: onRetry,
            child: const Text("다시 시도"),
          ),
        ],
      ),
    );
  }
}

// 사진 아래에 겹쳐 보여주는 설명. 밝은 사진 위에서도 읽을 수 있게 어두운 색을 깐다.
class _PhotoInfo extends StatefulWidget {
  const _PhotoInfo({required this.photo, required this.isMine});

  final Photo photo;
  final bool isMine;

  @override
  State<_PhotoInfo> createState() => _PhotoInfoState();
}

class _PhotoInfoState extends State<_PhotoInfo> {
  late final Future<User> _uploader = widget.isMine
      ? Future.value(Get.find<ProfileViewModel>().toUser())
      : UserManagerApi().getUserByUserId(userId: widget.photo.userId!);

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.25, 1],
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65), Colors.black87],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 48, pagePadding, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Uploader(uploader: _uploader, photo: photo),
                  ),
                  const SizedBox(width: 12),
                  LikeButton(photoId: photo.photoId, likes: photo.likes),
                ],
              ),
              const SizedBox(height: 4),
              _InfoItem(
                icon: Icons.location_on_outlined,
                // 다른 사람이 올린 사진은 동네까지만 보여준다.
                text: widget.isMine ? photo.location : photo.location.split(' ').take(3).join(' '),
              ),
              Row(
                spacing: 16,
                children: [
                  if (photo.tag.isNotEmpty)
                    Flexible(child: _InfoItem(icon: Icons.tag, text: tagLabel(photo.tag))),
                  // 받아 둔 조회수에는 지금 본 것이 들어 있지 않다.
                  _InfoItem(icon: Icons.visibility_outlined, text: "조회 ${photo.views + 1}"),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Uploader extends StatelessWidget {
  const _Uploader({required this.uploader, required this.photo});

  final Future<User> uploader;
  final Photo photo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FutureBuilder(
      future: uploader,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        return Row(
          children: [
            UserAvatar(userId: photo.userId!, photoId: snapshot.data?.profilePhotoId, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    waiting ? "" : snapshot.data?.accountName ?? "알 수 없음",
                    style: textTheme.titleSmall?.copyWith(color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (photo.updateDatetime != null)
                    Text(
                      formatDateKorean(photo.updateDatetime!),
                      style: textTheme.bodySmall?.copyWith(color: Colors.white70),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 16, color: Colors.white70),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
