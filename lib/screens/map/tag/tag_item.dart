import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TagItem extends StatelessWidget {
  const TagItem({super.key, required this.tagName, required this.remove});

  static const List<Color> _colors = [
    Color.fromRGBO(216, 189, 255, 1),
    Color.fromRGBO(216, 198, 255, 1),
    Color.fromRGBO(176, 235, 164, 1),
    Color.fromRGBO(249, 227, 191, 1),
    Color.fromRGBO(250, 179, 179, 1),
    Color.fromRGBO(179, 208, 250, 1),
    Color.fromRGBO(255, 202, 231, 1),
  ];
  final String tagName;
  final VoidCallback remove;

  // 같은 태그는 항상 같은 색으로 보여준다.
  Color get _color => _colors[tagName.hashCode.abs() % _colors.length];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        height: context.mediaQuery.size.height * 0.06,
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(10), // 전체 둥글게
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                tagName,
                style: TextStyle(
                  fontFamily: "NotoSansKR",
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            IconButton(
              onPressed: remove,
              icon: Icon(
                Icons.delete_outline,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
