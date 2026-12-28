import 'package:image_picker/image_picker.dart';

bool _picking = false;

/// 갤러리에서 사진을 고른다. 고르지 않으면 빈 목록.
/// [original]을 켜지 않으면 가로와 세로를 1080px까지 줄인다.
Future<List<XFile>> pickPhotos(int limit, {bool original = false}) async {
  // 갤러리를 여는 중에 또 열면 오류가 난다.
  if (_picking) return [];
  _picking = true;
  final double? maxSize = original ? null : 1080;
  try {
    final picker = ImagePicker();
    if (limit > 1) {
      return await picker.pickMultiImage(maxWidth: maxSize, maxHeight: maxSize, limit: limit);
    }
    final photo = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: maxSize,
      maxHeight: maxSize,
    );
    return [if (photo != null) photo];
  } finally {
    _picking = false;
  }
}
