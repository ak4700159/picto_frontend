import 'dart:io';

import 'package:hive/hive.dart';
import 'package:picto_frontend/services/auth_session.dart';

/// 로그인한 계정의 상자를 연다. 한 기기에서 계정을 바꿔도 서로의 자료가 보이지 않게 따로 저장한다.
Future<Box> openAccountBox(String name) async {
  final accountName = '${name}_${AuthSession().ownerId}';
  // 계정을 나누지 않던 때의 자료는 업데이트한 뒤 처음 로그인한 계정으로 옮긴다.
  if (await Hive.boxExists(name)) {
    final old = await Hive.openLazyBox(name);
    final file = File(old.path!);
    await old.close();
    await file.rename('${file.parent.path}/$accountName.hive');
  }
  return Hive.openBox(accountName);
}
