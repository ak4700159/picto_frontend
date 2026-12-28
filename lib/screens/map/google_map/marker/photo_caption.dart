import 'package:flutter/material.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/utils/functions.dart';

/// 사진을 찍은 동네와 올린 날
class PhotoCaption extends StatelessWidget {
  const PhotoCaption({super.key, required this.photo});

  final Photo photo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          // 다른 사람의 사진도 있으므로 번지까지는 보여주지 않는다.
          photo.location.split(' ').take(3).join(' '),
          style: textTheme.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (photo.updateDatetime case final time?)
          Text(
            formatDateKorean(time).substring(0, "0000년 00월 00일".length),
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
