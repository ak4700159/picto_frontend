import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/config/user_config.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/screens/map/google_map/marker/picto_marker.dart';
import 'package:picto_frontend/screens/profile/profile_modify_dialog.dart';
import 'package:picto_frontend/screens/profile/profile_view_model.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/photo_image.dart';

import '../../utils/functions.dart';
import 'latest_like_photos.dart';

class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});

  final profileViewModel = Get.find<ProfileViewModel>();
  final folderViewModel = Get.find<FolderViewModel>();
  final userConfig = Get.find<UserConfig>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // 수정하기 버튼
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 24.0, right: 8),
                  child: TextButton(
                    // 사용자 프로필 수정 팝업 생성
                    onPressed: showProfileModifyDialog,
                    child: Text(
                      "수정하기",
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: AppConfig.mainColor,
                        fontFamily: "NotoSansKR",
                      ),
                    ),
                  ),
                )
              ],
            ),
            // 사용자 계정 정보
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Obx(() => Column(
                      children: [
                        Container(
                          width: MediaQuery.sizeOf(context).width * 0.8,
                          padding: EdgeInsets.only(
                            bottom: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Color.fromRGBO(179, 208, 250, 0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  profileViewModel.accountName.value,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                    fontFamily: "NotoSansKR",
                                  ),
                                ),
                              ),
                              Text(
                                profileViewModel.email.value,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.grey,
                                  fontFamily: "NotoSansKR",
                                ),
                              ),
                              Text(
                                profileViewModel.intro.value,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey,
                                  fontFamily: "NotoSansKR",
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ))
              ],
            ),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.05,
            ),
            // 사용자 프로필
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    Container(
                      width: MediaQuery.sizeOf(context).width * 0.4,
                      height: MediaQuery.sizeOf(context).width * 0.4,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300, width: 0.5),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Obx(() => _getProfileWidget()),
                    ),
                    Positioned(
                      top: 1,
                      right: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(color: Colors.grey, blurRadius: 1, spreadRadius: 0.5),
                          ],
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: IconButton(
                          onPressed: () {
                            // 프로필 사진 수정 및 선택  화면
                            _showProfilePhotoBottomSheet(context);
                          },
                          icon: Icon(
                            Icons.edit,
                            size: 30,
                            color: AppConfig.mainColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.02,
            ),
            Container(
              margin: EdgeInsets.all(16),
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                  border: BorderDirectional(bottom: BorderSide(width: 1, color: Colors.grey))),
              child: Row(
                children: [
                  Icon(
                    Icons.favorite,
                    color: AppConfig.mainColor,
                  ),
                  Text(
                    "  좋아요 누른 사진",
                    style: TextStyle(
                      fontSize: 14,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: LatestLikePhotos(),
            ),

            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.02,
            ),

            // 마커 설정
            Container(
              margin: EdgeInsets.only(top: 16, left: 16, right: 16),
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                  border: BorderDirectional(bottom: BorderSide(width: 1, color: Colors.grey))),
              child: Row(
                children: [
                  Icon(
                    Icons.map,
                    color: AppConfig.mainColor,
                  ),
                  Text(
                    "  마커 노출 옵션",
                    style: TextStyle(
                      fontSize: 14,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: MediaQuery.sizeOf(context).width,
              margin: EdgeInsets.only(bottom: 8, left: 8, right: 8),
              padding: EdgeInsets.all(8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _getMarkerOption(
                        context,
                        text: "내 사진",
                        setting: userConfig.showMyPhotos,
                        corner: BorderRadius.only(topLeft: Radius.circular(25)),
                      ),
                      _getMarkerOption(
                        context,
                        text: "폴더 사진",
                        setting: userConfig.showFolderPhotos,
                        corner: BorderRadius.only(topRight: Radius.circular(25)),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _getMarkerOption(
                        context,
                        text: "주변 사진",
                        setting: userConfig.showAroundPhotos,
                        corner: BorderRadius.only(bottomLeft: Radius.circular(25)),
                      ),
                      _getMarkerOption(
                        context,
                        text: "대표 사진",
                        setting: userConfig.showRepresentativePhotos,
                        corner: BorderRadius.only(bottomRight: Radius.circular(25)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Container(
              margin: EdgeInsets.only(top: 16, left: 16, right: 16),
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                  border: BorderDirectional(bottom: BorderSide(width: 1, color: Colors.grey))),
              child: Row(
                children: [
                  Icon(
                    Icons.settings,
                    color: AppConfig.mainColor,
                  ),
                  Text(
                    " 기타 옵션",
                    style: TextStyle(
                      fontSize: 14,
                      fontFamily: "NotoSansKR",
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(4),
              child: Wrap(
                children: [
                  _getOptionButton(
                    icon: Icons.lock_reset,
                    text: "비밀번호 재설정",
                    onPressed: showPasswordChangePopup,
                  ),
                  _getOptionButton(
                    icon: Icons.exit_to_app,
                    text: "로그아웃",
                    onPressed: () => showSelectionDialog(
                      context: context,
                      content: "로그아웃 하시겠습니까?",
                      positiveEvent: Get.find<LoginViewModel>().logout,
                    ),
                  ),
                  _getOptionButton(
                    icon: Icons.delete,
                    text: "계정삭제",
                    onPressed: () =>
                        showWithdrawPopup(onDeleted: Get.find<LoginViewModel>().leaveApp),
                  ),
                ],
              ),
            ),
            // 위로 올릴 수 있도록
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _getOptionButton({
    required IconData icon,
    required String text,
    required VoidCallback onPressed,
  }) {
    return TextButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          Text(
            "  $text",
            style: TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _getProfileWidget() {
    final photo = profileViewModel.profilePhoto.value;
    if (photo == null) {
      return Icon(
        Icons.person,
        size: 100,
        color: Colors.grey.shade300,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: PhotoImage(imageData: photo),
    );
  }

  void _showProfilePhotoBottomSheet(BuildContext context) {
    final photos = folderViewModel.getMyPhotos();
    Get.bottomSheet(
      Container(
        height: MediaQuery.sizeOf(context).height * 0.8,
        width: MediaQuery.sizeOf(context).width,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(20),
              topLeft: Radius.circular(20),
            )),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.1,
                  child: Obx(
                    () => profileViewModel.selectedPictoMarker.value != null
                        ? TextButton(
                            onPressed: profileViewModel.applyProfilePhoto,
                            child: Text(
                              "적용하기",
                              style: TextStyle(
                                color: AppConfig.mainColor,
                                fontFamily: "NotoSansKR",
                                fontWeight: FontWeight.w500,
                                fontSize: 18,
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              "대표 사진을 선택해주세요",
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontFamily: "NotoSansKR",
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                  ),
                ),
                // 사진 리스트
              ],
            ),
            _getProfilePhotos(context, photos),
          ],
        ),
      ),
    );
  }

  Widget _getProfilePhotos(BuildContext context, Future<List<PictoMarker>> photos) {
    return FutureBuilder(
      future: photos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Center(child: CircularProgressIndicator()),
            ],
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              "데이터를 조회할 수 없습니다...",
              style: TextStyle(
                color: Colors.grey,
                fontFamily: "NotoSansKR",
                fontWeight: FontWeight.w400,
              ),
            ),
          );
        }

        return SizedBox(
          width: MediaQuery.sizeOf(context).width,
          height: MediaQuery.sizeOf(context).height * 0.45,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // 1개의 행에 항목을 2개씩
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, idx) {
              return _getProfilePhotoTile(snapshot.data![idx], context);
            },
          ),
        );
      },
    );
  }

  Widget _getProfilePhotoTile(PictoMarker marker, BuildContext context) {
    return GestureDetector(
      onTap: () {
        profileViewModel.selectProfilePhoto(marker);
      },
      child: Container(
        padding: EdgeInsets.all(3),
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: PhotoImage(
                      imageData: marker.imageData,
                      width: MediaQuery.sizeOf(context).width * 0.5,
                      height: MediaQuery.sizeOf(context).width * 0.5,
                    ),
                  ),
                  Text(
                    "장소 : ${marker.photo.location}",
                    style: TextStyle(
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w400,
                        fontSize: 9,
                        overflow: TextOverflow.fade),
                  ),
                  Text(
                    "저장 일시 : ${formatDateKorean(marker.photo.updateDatetime!)}",
                    style: TextStyle(
                        color: Colors.black,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w400,
                        fontSize: 9,
                        overflow: TextOverflow.fade),
                  ),
                ],
              ),
            ),
            Obx(() => Positioned(
                  child: profileViewModel.selectedPictoMarker.value?.photo.photoId ==
                          marker.photo.photoId
                      ? Icon(
                          Icons.check_box,
                          color: AppConfig.mainColor,
                          size: 30,
                        )
                      : Icon(
                          Icons.check_box_outline_blank,
                          color: Colors.grey.shade300,
                          size: 30,
                        ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _getMarkerOption(
    BuildContext context, {
    required String text,
    required RxBool setting,
    required BorderRadius corner,
  }) {
    return Container(
      padding: EdgeInsets.only(top: 5, bottom: 5, left: 8),
      decoration: BoxDecoration(
        borderRadius: corner,
        border: Border.all(color: Colors.grey, width: 0.5),
      ),
      width: MediaQuery.sizeOf(context).width * 0.4,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontFamily: "NotoSansKR",
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Obx(() => Checkbox(
                  activeColor: AppConfig.mainColor,
                  value: setting.value,
                  onChanged: (_) => userConfig.toggle(setting),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  side: const BorderSide(
                    color: Colors.grey,
                    width: 1,
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
