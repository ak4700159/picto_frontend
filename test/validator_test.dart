import 'package:flutter_test/flutter_test.dart';
import 'package:picto_frontend/utils/validator.dart';

void main() {
  test('이메일 형식을 확인한다', () {
    expect(emailValidator('user@example.com'), isNull);
    for (final wrong in ['', 'user', 'user@', 'user@example', 'us er@example.com']) {
      expect(emailValidator(wrong), isNotNull, reason: wrong);
    }
  });

  test('새 비밀번호는 서버와 같이 8자 이상 64자 이하여야 한다', () {
    expect(newPasswdValidator('a' * 8), isNull);
    expect(newPasswdValidator('a' * 64), isNull);
    for (final wrong in ['', 'a' * 7, 'a' * 65]) {
      expect(newPasswdValidator(wrong), isNotNull, reason: wrong);
    }
  });

  test('예전에 정한 짧은 비밀번호로도 로그인할 수 있다', () {
    expect(passwdValidator('1234'), isNull);
    expect(passwdValidator(''), isNotNull);
  });

  test('폴더 이름은 20자까지이고 기본 폴더의 이름은 쓸 수 없다', () {
    expect(folderNameValidator('여행'), isNull);
    expect(folderNameValidator('가' * 20), isNull);
    for (final wrong in ['', '   ', '가' * 21, 'default', ' default ']) {
      expect(folderNameValidator(wrong), isNotNull, reason: wrong);
    }
  });

  test('폴더 설명은 50자, 한 줄 소개는 100자까지 쓸 수 있다', () {
    expect(folderContentValidator('가' * 50), isNull);
    expect(folderContentValidator('가' * 51), isNotNull);
    expect(introValidator(''), isNull);
    expect(introValidator('가' * 100), isNull);
    expect(introValidator('가' * 101), isNotNull);
  });
}
