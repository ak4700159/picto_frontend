import 'package:flutter/material.dart';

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
