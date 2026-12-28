import 'package:image_picker/image_picker.dart';

/// 갤러리에서 사진을 고른다. 고르지 않으면 빈 목록
Future<List<XFile>> pickPhotos(int limit) async {
  final picker = ImagePicker();
  if (limit > 1) {
    return picker.pickMultiImage(maxWidth: 1080, maxHeight: 1080, limit: limit);
  }
  final photo =
      await picker.pickImage(source: ImageSource.gallery, maxWidth: 1080, maxHeight: 1080);
  return [if (photo != null) photo];
}
