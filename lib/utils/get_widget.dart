import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/photo_store_service/photo_store_api.dart';
import 'functions.dart';

InputDecoration getCustomInputDecoration({
  required String label,
  required BorderRadius borderRadius,
  BorderSide? borderSide,
  String? hintText,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    filled: true,
    fillColor: Color.fromRGBO(217, 217, 217, 0.19),
    errorMaxLines: 2,
    errorBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.red),
      borderRadius: borderRadius,
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: borderSide ?? BorderSide.none,
      borderRadius: borderRadius,
    ),
    border: OutlineInputBorder(
      borderSide: borderSide ?? BorderSide.none,
      borderRadius: borderRadius,
    ),
    hintStyle: TextStyle(
      fontFamily: "NotoSansKR",
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: Colors.black,
    ),
    labelStyle: TextStyle(
      fontFamily: "NotoSansKR",
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: Colors.grey,
    ),
    labelText: label,
    hintText: hintText,
    suffixIcon: suffixIcon,
  );
}

// 사용자의 프로필 사진. 사진이 없으면 사람 아이콘을 보여준다.
// size는 화면 너비에 대한 크기, scale은 내려받을 사진의 배율이며 둘 다 0~1 사이의 값이다.
Widget getUserProfile({
  required User user,
  required BuildContext context,
  required double size,
  required double scale,
}) {
  final width = MediaQuery.sizeOf(context).width * size;
  return FutureBuilder(
    future: PhotoStoreApi().downloadUserProfile(userId: user.userId, scale: scale),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return SizedBox(
          height: width,
          width: width,
          child: Center(
            child: SizedBox(
              height: width / 2,
              width: width / 2,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.grey,
              ),
            ),
          ),
        );
      }

      if (snapshot.data == null) {
        return SizedBox(
          height: width,
          width: width,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: Colors.grey.shade50,
            child: Icon(Icons.person, color: getColorFromUserId(user.userId)),
          ),
        );
      }
      return CircleAvatar(
        radius: width / 1.5,
        backgroundColor: Colors.grey.shade50,
        backgroundImage: MemoryImage(snapshot.data!),
      );
    },
  );
}
