import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/screens/map/top_box.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/widgets/address_text.dart';

import 'main_frame_view_model.dart';

void showLocationBottomSheet(BuildContext context) {
  final position = Get.find<GoogleMapViewModel>().currentPosition.value;
  final mapViewModel = Get.find<MapViewModel>();

  showModalBottomSheet(
    useRootNavigator: true,
    context: context,
    builder: (context) {
      return Container(
        padding: EdgeInsets.all(8),
        height: MediaQuery.sizeOf(context).height * 0.23,
        width: MediaQuery.sizeOf(context).width * 0.8,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(20),
            topLeft: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_frames,
                    color: AppConfig.mainColor,
                    size: 22,
                  ),
                  Text(
                    "  액자 저장하기",
                    style: TextStyle(
                      fontSize: 17,
                      color: Colors.black,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            TopBox(size: 0.01),
            // 지역 정보  + 현재 시간
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: AddressText(
                    position: position,
                    style: TextStyle(
                      fontSize: 17,
                      color: Colors.black,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Text(
                    formatDateKorean(DateTime.now().millisecondsSinceEpoch),
                    maxLines: 2,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: position == null ? null : mapViewModel.sendFrame,
              child: Text(
                "현재 위치 저장",
                style: TextStyle(
                  fontSize: 15,
                  color: AppConfig.mainColor,
                  fontFamily: "NotoSansKR",
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
