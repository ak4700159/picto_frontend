import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/screens/map/top_box.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/picto_logo.dart';

import '../../../config/app_config.dart';
import '../../../utils/get_widget.dart';
import '../../../utils/validator.dart';

class FolderCreateScreen extends StatelessWidget {
  FolderCreateScreen({super.key});

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final contentController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus(); // 외부 터치 시 키보드 내림
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          automaticallyImplyLeading: false,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.folder_rounded,
                color: AppConfig.mainColor,
                size: 30,
              ),
              Text(
                "  폴더 생성",
                style: TextStyle(
                  fontFamily: "NotoSansKR",
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TopBox(size: 0.05),
                  PictoLogo(
                    scale: 1.5,
                    fontSize: 0,
                  ),
                  Container(
                    padding: EdgeInsets.all(8),
                    width: MediaQuery.sizeOf(context).width * 0.9,
                    child: TextFormField(
                      style: TextStyle(
                          fontSize: 12, fontFamily: "NotoSansKR", fontWeight: FontWeight.w600),
                      controller: nameController,
                      validator: folderNameValidator,
                      decoration: getCustomInputDecoration(
                        label: "폴더 제목",
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide(color: Colors.grey, width: 1),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(8),
                    width: MediaQuery.sizeOf(context).width * 0.9,
                    child: TextFormField(
                      style: TextStyle(
                          fontSize: 12, fontFamily: "NotoSansKR", fontWeight: FontWeight.w600),
                      controller: contentController,
                      validator: folderContentValidator,
                      maxLines: 10,
                      decoration: getCustomInputDecoration(
                        label: "폴더 내용",
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide(color: Colors.grey, width: 1),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(8),
                    width: MediaQuery.sizeOf(context).width * 0.9,
                    child: FloatingActionButton(
                      backgroundColor: AppConfig.mainColor,
                      onPressed: _createFolder,
                      child: Text(
                        "폴더 생성하기",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontFamily: "NotoSansKR",
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createFolder() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    try {
      await FolderManagerApi().createFolder(
        folderName: nameController.text.trim(),
        content: contentController.text.trim(),
      );
      await Get.find<FolderViewModel>().resetFolder();
      Get.back();
      showMsgPopup(msg: "새로운 폴더가 생성되었습니다.", space: 0.4);
    } on DioException catch (e) {
      showErrorPopup(errorMessage(e, "폴더를 만들지 못했습니다."));
    }
  }
}
