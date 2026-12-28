import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:picto_frontend/services/photo_store_service/photo_cache.dart';

void main() {
  late PhotoCache<int> cache;
  late int downloads;

  Future<Uint8List?> Function() photo(int bytes) => () async {
        downloads++;
        return Uint8List(bytes);
      };

  setUp(() {
    cache = PhotoCache(maxBytes: 100);
    downloads = 0;
  });

  test('한 번 받은 사진은 다시 받지 않는다', () async {
    await cache.get(1, photo(10));
    expect((await cache.get(1, photo(10)))?.length, 10);
    expect(downloads, 1);
  });

  test('같은 사진을 동시에 찾으면 한 번만 받는다', () async {
    final photos = await Future.wait([for (var i = 0; i < 5; i++) cache.get(1, photo(10))]);
    expect(photos.every((found) => found?.length == 10), isTrue);
    expect(downloads, 1);
  });

  test('용량을 넘으면 가장 오래 보지 않은 사진부터 버린다', () async {
    await cache.get(1, photo(40));
    await cache.get(2, photo(40));
    cache[1]; // 1번을 다시 봤으므로 2번이 먼저 버려진다.
    await cache.get(3, photo(40));
    expect([cache[1] != null, cache[2] != null, cache[3] != null], [true, false, true]);
  });

  test('용량보다 큰 사진은 보여 주기만 하고 기억하지 않는다', () async {
    expect((await cache.get(1, photo(200)))?.length, 200);
    expect(cache[1], isNull);
    await cache.get(2, photo(100));
    expect(cache[2], isNotNull);
  });

  test('받지 못한 사진은 다음에 다시 받는다', () async {
    expect(await cache.get(1, () async => null), isNull);
    await expectLater(cache.get(1, () async => throw StateError("끊김")), throwsStateError);
    expect((await cache.get(1, photo(10)))?.length, 10);
  });

  test('받는 사이에 비우면 이전 사진을 기억하지 않는다', () async {
    final old = Completer<Uint8List?>();
    final loading = cache.get(1, () => old.future);
    cache.clear(); // 로그아웃
    final next = cache.get(1, photo(20)); // 다른 계정으로 로그인
    old.complete(Uint8List(10));
    expect((await loading)?.length, 10);
    expect((await next)?.length, 20);
    expect(cache[1]?.length, 20);
  });
}
