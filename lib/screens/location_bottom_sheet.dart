import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/main_frame_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/address_text.dart';

/// 현재 위치를 저장하는 창
void showLocationBottomSheet() {
  final position = Get.find<GoogleMapViewModel>().currentPosition.value;
  showPictoSheet(
    title: "이 위치 저장",
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "지금 있는 곳을 저장해 두면 나중에 이곳에 사진을 올릴 수 있어요. 5곳까지 저장할 수 있어요.",
              style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: PictoColors.surface,
                borderRadius: PictoRadius.medium,
              ),
              child: Row(
                spacing: 12,
                children: [
                  const Icon(Icons.location_on, color: PictoColors.primary),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        AddressText(position: position, style: textTheme.titleSmall),
                        Text(
                          formatDateKorean(DateTime.now().millisecondsSinceEpoch),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: position == null ? null : Get.find<MapViewModel>().sendFrame,
              child: const Text("저장"),
            ),
          ],
        ),
      );
    },
  );
}
