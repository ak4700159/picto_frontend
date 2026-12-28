import 'package:flutter/widgets.dart';

class TopBox extends StatelessWidget {
  const TopBox({super.key, required this.size});

  // 화면 높이에 대한 비율
  final double size;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return SizedBox(width: screen.width, height: screen.height * size);
  }
}
