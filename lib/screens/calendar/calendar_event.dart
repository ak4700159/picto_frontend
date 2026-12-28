// 캘린더에 보여줄 사진 한 장
class CalendarEvent {
  CalendarEvent({
    required this.photoId,
    required this.uploadTime,
    required this.location,
    required this.folderNames,
    required this.accountName,
  });

  final int photoId;
  final int uploadTime;
  final String location;

  // 사진이 들어 있는 폴더
  final List<String> folderNames;

  // 공유한 사람
  final String accountName;
}
