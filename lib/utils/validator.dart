String? emailValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return '이메일을 입력해주세요.';
  } else {
    String pattern =
        r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$';
    RegExp regExp = RegExp(pattern);
    if (!regExp.hasMatch(value!)) {
      return '잘못된 이메일 형식입니다.';
    }
  }
  return null;
}

String? emailCodeValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return '인증코드를 작성해주세요.';
  }
  return null;
}

// 로그인할 때는 빈칸만 확인한다. 맞는 비밀번호인지는 서버가 판단한다.
String? passwdValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return '비밀번호를 입력해주세요.';
  }
  return null;
}

// 새로 정하는 비밀번호. 서버와 같은 기준(8~64자)
String? newPasswdValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return '비밀번호를 입력해주세요.';
  }
  if (value!.length < 8 || value.length > 64) {
    return '비밀번호는 8자 이상 64자 이하로 입력해주세요.';
  }
  return null;
}

String? folderNameValidator(String? value) {
  final name = value?.trim() ?? "";
  if (name.isEmpty) {
    return '텍스트를 입력해주세요.';
  }
  if (name.length > 20) {
    return '20자 이하로 입력해주세요.';
  }
  if (name == "default") {
    return '기본 폴더와 같은 이름은 쓸 수 없습니다.';
  }
  return null;
}

String? folderContentValidator(String? value) {
  final content = value?.trim() ?? "";
  if (content.isEmpty) {
    return '텍스트를 입력해주세요.';
  }
  if (content.length > 50) {
    return '50자 이하로 입력해주세요.';
  }
  return null;
}

String? nameValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return '이름을 입력해주세요.';
  }
  if (value!.length > 10) {
    return "10자 이하로 입력해주세요";
  }
  return null;
}

String? introValidator(String? value) {
  if ((value?.length ?? 0) > 100) {
    return "100자 이하로 입력해주세요";
  }
  return null;
}

String? accountValidator(String? value) {
  if (value?.isEmpty ?? true) {
    return 'PICTO에서 사용할 별명을 입력해주세요.';
  }
  if (value!.length > 10) {
    return "10자 이하로 입력해주세요";
  }
  return null;
}
