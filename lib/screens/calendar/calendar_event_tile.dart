import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/photo/open_photo.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';

class CalendarEventTile extends StatelessWidget {
  const CalendarEventTile({super.key, required this.event});

  final CalendarEvent event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      margin: const EdgeInsets.only(left: 8, right: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 1,
            color: Colors.grey.shade400,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 사진
          _getPhotoTile(context),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "  장소 ",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    color: PictoColors.primary,
                    fontWeight: FontWeight.w800, // Bold
                    fontSize: 12),
              ),
              Text(
                "  공유시간 ",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    color: PictoColors.primary,
                    fontWeight: FontWeight.w800, // Bold
                    fontSize: 12),
              ),
              Text(
                "  공유자 ",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    color: PictoColors.primary,
                    fontWeight: FontWeight.w800, // Bold
                    fontSize: 12),
              ),
              Text(
                "  저장된 폴더 ",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    color: PictoColors.primary,
                    fontWeight: FontWeight.w800, // Bold
                    fontSize: 12),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                " ${event.location}",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w600, // Bold
                    fontSize: 12),
              ),
              Text(
                " ${formatDateKorean(event.uploadTime)}",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w600, // Bold
                    fontSize: 12),
              ),
              Text(
                " ${event.accountName}",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w600, // Bold
                    fontSize: 12),
              ),
              Text(
                " ${event.folderNames.join(', ')}",
                style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w600, // Bold
                    fontSize: 12),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _getPhotoTile(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width * 0.2;
    return SizedBox.square(
      dimension: size,
      child: PhotoThumbnail(
        photoId: event.photoId,
        onTap: () {
          final photo = Get.find<FolderViewModel>().getPhoto(photoId: event.photoId);
          if (photo != null) openPhoto(photo);
        },
      ),
    );
  }
}
