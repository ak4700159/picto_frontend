import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_result_image.dart';
import 'package:picto_frontend/screens/map/top_box.dart';

import '../../models/comfyui_result_photo.dart';
import 'comfyui_view_model.dart';
import 'recent_result_photos.dart';

class UpscalingScreen extends StatelessWidget {
  UpscalingScreen({super.key});

  final comfyuiViewModel = Get.find<ComfyuiViewModel>();

  @override
  Widget build(BuildContext context) {
    final double fullWidth = MediaQuery.of(context).size.width * 0.9;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          TopBox(size: 0.05),
          Obx(() => comfyuiViewModel.upscaleJob.value != null
              ? _getAnimationPhoto(context)
              : _getSelection(context)),
          Obx(
            () => comfyuiViewModel.upscaleJob.value != null
                ? SizedBox(
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.height * 0.03,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          onPressed: () {
                            comfyuiViewModel.reset();
                          },
                          icon: Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  )
                : SizedBox(height: MediaQuery.of(context).size.height * 0.03),
          ),
          // 최근 사진 조회 타이틀
          Container(
            width: fullWidth,
            margin: EdgeInsets.only(top: 16, left: 16, right: 16),
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
                border: BorderDirectional(bottom: BorderSide(width: 1, color: Colors.grey))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Icon(
                  Icons.photo,
                  color: PictoColors.primary,
                ),
                Row(
                  children: [
                    Text(
                      " 최근 업스케일링 사진",
                      style: TextStyle(
                        fontSize: 14,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Obx(() => Text(
                          " ${comfyuiViewModel.previousPhotos.where((p) => p.type == ComfyuiPhotoType.upscaling).length} / 10 (10장까지 저장) ",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey,
                            fontFamily: "NotoSansKR",
                            fontWeight: FontWeight.w500,
                          ),
                        )),
                  ],
                ),
              ],
            ),
          ),
          // 최근 사진 리스트
          RecentResultPhotos(type: ComfyuiPhotoType.upscaling),
          // 여백
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.2,
          ),
        ],
      ),
    );
  }

  // 갤러리에서 사진 선택 화면
  Widget _getSelection(BuildContext context) {
    return Container(
      width: MediaQuery.sizeOf(context).width * 0.9,
      height: MediaQuery.sizeOf(context).width * 0.9,
      decoration:
          BoxDecoration(borderRadius: BorderRadius.circular(15), color: Colors.grey.shade100),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: () {
              comfyuiViewModel.upscalePhoto();
            },
            icon: Icon(
              Icons.add_photo_alternate_outlined,
              color: Colors.grey.shade400,
              size: 50,
            ),
          ),
          Text(
            "업스케일링할 사진을 선택해주세요.",
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            "선택하는 순간 바로 실행됩니다.",
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w700,
            ),
          )
        ],
      ),
    );
  }

  // 사진 선택시 -> 로딩 -> 애니메이션 -> 결과 확인
  Widget _getAnimationPhoto(BuildContext context) {
    return Container(
      width: MediaQuery.sizeOf(context).width * 0.9,
      height: MediaQuery.sizeOf(context).width * 0.9,
      decoration:
          BoxDecoration(borderRadius: BorderRadius.circular(15), color: Colors.grey.shade300),
      child: FutureBuilder(
        future: comfyuiViewModel.upscaleJob.value,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
                child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: PictoColors.primary,
                ),
                Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    "1~2분 정도 소요됩니다. 잠시만 기다려주세요!",
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w700),
                  ),
                )
              ],
            ));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  "업스케일링에 실패했습니다.",
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.black,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w700),
                ),
              ),
            );
          }

          return ComfyuiResultImage(
            originalImage: snapshot.data!.original,
            upscaledImage: snapshot.data!.result,
          );
        },
      ),
    );
  }
}
