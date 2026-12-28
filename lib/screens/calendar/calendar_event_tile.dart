import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

/// 캘린더에서 고른 날의 사진 한 장
class CalendarEventTile extends StatelessWidget {
  const CalendarEventTile({super.key, required this.event, required this.showsDate});

  final CalendarEvent event;

  // 여러 날의 사진을 함께 보여줄 때는 시각 앞에 날짜를 붙인다.
  final bool showsDate;

  void _open() {
    final photo = Get.find<FolderViewModel>().getPhoto(photoId: event.photoId);
    if (photo != null) openPhoto(photo);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final time = DateFormat(showsDate ? 'M월 d일 HH:mm' : 'HH:mm')
        .format(DateTime.fromMillisecondsSinceEpoch(event.uploadTime));
    return InkWell(
      onTap: _open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 8),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 72,
              child: PhotoThumbnail(photoId: event.photoId),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    event.location,
                    style: textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text("${event.accountName} · $time", style: textTheme.bodySmall),
                  Row(
                    spacing: 4,
                    children: [
                      const Icon(Icons.folder_outlined, size: 14, color: PictoColors.subInk),
                      Expanded(
                        child: Text(
                          event.folderNames.join(', '),
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
