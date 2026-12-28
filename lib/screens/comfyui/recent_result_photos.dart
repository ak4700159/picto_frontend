import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';
import 'package:picto_frontend/utils/functions.dart';

/// 최근 결과 사진 목록(최신순)
class RecentResultPhotos extends StatelessWidget {
  const RecentResultPhotos({super.key, required this.type});

  final ComfyuiPhotoType type;

  @override
  Widget build(BuildContext context) => Obx(() => _getPhotos(context));

  Widget _getPhotos(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final width = MediaQuery.sizeOf(context).width;
    final comfyuiViewModel = Get.find<ComfyuiViewModel>();
    // 최신순 정렬
    var photos = comfyuiViewModel.previousPhotos.where((p) => p.type == type).toList();
    photos.sort((a, b) => b.createdTime.compareTo(a.createdTime));
    return photos.isEmpty
        ? SizedBox(
            height: height * 0.05,
            child: Center(
              child: Text(
                "조회된 사진이 없습니다.",
                style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontFamily: "NotoSansKR",
                    fontWeight: FontWeight.w400),
              ),
            ),
          )
        : SizedBox(
            height: height * 0.25,
            width: width,
            child: GridView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  crossAxisSpacing: 0,
                  mainAxisSpacing: 0,
                  childAspectRatio: 1.2),
              itemBuilder: (context, idx) {
                return Container(
                  padding: EdgeInsets.only(left: 4, right: 4, top: 12, bottom: 12),
                  child: Column(
                    children: [
                      SizedBox(
                        height: width * 0.4,
                        width: width * 0.4,
                        child: GestureDetector(
                          onTap: () {
                            Get.toNamed('/comfyui/photo', arguments: {
                              "data": photos[idx].data,
                            });
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: Image.memory(
                              photos[idx].data,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        formatDateKorean(photos[idx].createdTime),
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey,
                            fontFamily: "NotoSansKR",
                            fontWeight: FontWeight.w400),
                      )
                    ],
                  ),
                );
              },
            ),
          );
  }
}
