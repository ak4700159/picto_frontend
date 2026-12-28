import 'dart:typed_data';

/// 내려받은 사진을 기억한다. [maxBytes]를 넘으면 가장 오래 보지 않은 사진부터 버린다.
/// 올린 사진의 파일은 바뀌지 않으므로 다시 확인할 필요가 없다.
class PhotoCache<K> {
  PhotoCache({required this.maxBytes});

  final int maxBytes;

  // Map은 넣은 순서를 지키므로, 볼 때마다 다시 넣으면 맨 앞이 가장 오래 보지 않은 사진이다.
  final Map<K, Uint8List> _photos = {};
  final Map<K, Future<Uint8List?>> _loading = {};
  int _bytes = 0;

  Uint8List? operator [](K key) {
    final photo = _photos.remove(key);
    if (photo != null) _photos[key] = photo;
    return photo;
  }

  /// 기억한 사진을 돌려주거나 [download]로 받는다. 같은 사진을 동시에 찾으면 한 번만 받고,
  /// 받지 못한 결과(null)는 기억하지 않는다.
  Future<Uint8List?> get(K key, Future<Uint8List?> Function() download) async {
    return this[key] ?? await (_loading[key] ??= _load(key, download));
  }

  Future<Uint8List?> _load(K key, Future<Uint8List?> Function() download) async {
    final loading = _loading;
    try {
      final photo = await download();
      // 받는 사이에 비웠으면 이전 계정의 사진이므로 기억하지 않는다.
      if (photo != null && loading.containsKey(key)) _add(key, photo);
      return photo;
    } finally {
      loading.remove(key);
    }
  }

  void _add(K key, Uint8List photo) {
    remove(key);
    _photos[key] = photo;
    _bytes += photo.length;
    while (_bytes > maxBytes) {
      remove(_photos.keys.first);
    }
  }

  void remove(K key) => _bytes -= _photos.remove(key)?.length ?? 0;

  void clear() {
    _photos.clear();
    _loading.clear();
    _bytes = 0;
  }
}
