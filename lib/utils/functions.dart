import 'dart:ui';

Color getColorFromUserId(int userId) {
  final int hash = userId.hashCode;
  final int r = (hash & 0xFF0000) >> 16;
  final int g = (hash & 0x00FF00) >> 8;
  final int b = (hash & 0x0000FF);
  return Color.fromARGB(255, r, g, b);
}

String formatDate(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
  return date.toLocal().toString().substring(0, "0000-00-00 00:00".length);
}

String formatDateKorean(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();

  final year = date.year.toString();
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return "$year년 $month월 $day일 $hour시 $minute분";
}

String getKoreanWeekday(int weekday) {
  const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  return weekdays[(weekday - 1) % 7]; // DateTime.weekday는 1(월) ~ 7(일)
}

String convertNaturalKorean(String target) {
  final RegExp emoji = RegExp(
      r'(\u00a9|\u00ae|[\u2000-\u3300]|\ud83c[\ud000-\udfff]|\ud83d[\ud000-\udfff]|\ud83e[\ud000-\udfff])');
  String fullText = '';
  List<String> words = target.split(' ');
  for (var i = 0; i < words.length; i++) {
    String word = words[i];
    // *, # 제거
    word = word.replaceAll('*', '').replaceAll('#', '').replaceAll(':', '  ');
    fullText += emoji.hasMatch(word)
        ? word
        : word.replaceAllMapped(RegExp(r'(\S)(?=\S)'), (m) => '${m[1]}\u200D');
    if (i < words.length - 1) fullText += ' ';
  }
  return fullText;
}
