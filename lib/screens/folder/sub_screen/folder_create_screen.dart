import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/utils/validator.dart';
import 'package:picto_frontend/widgets/loading_button.dart';

class FolderCreateScreen extends StatefulWidget {
  const FolderCreateScreen({super.key});

  @override
  State<FolderCreateScreen> createState() => _FolderCreateScreenState();
}

class _FolderCreateScreenState extends State<FolderCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contentController = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _createFolder() async {
    if (_creating || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _creating = true);
    final isCurrent = AuthSession().watchLogin();
    try {
      await FolderManagerApi().createFolder(
        folderName: _nameController.text.trim(),
        content: _contentController.text.trim(),
      );
    } on DioException catch (e) {
      if (mounted) setState(() => _creating = false);
      if (isCurrent()) showErrorPopup(errorMessage(e, "폴더를 만들지 못했습니다."));
      return;
    }
    if (!isCurrent()) return;
    try {
      await Get.find<FolderViewModel>().resetFolder();
    } on DioException {
      // 폴더는 만들어졌다. 폴더 목록을 아래로 당기면 다시 받는다.
    }
    if (mounted) closeScreen(context);
    if (isCurrent()) showMsgPopup("새 폴더를 만들었습니다.");
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text("폴더 만들기")),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(pagePadding, 16, pagePadding, 16),
                  children: [
                    Text("어떤 사진을 모을까요?", style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      "만든 뒤에 친구를 초대할 수 있어요.",
                      style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameController,
                      autofocus: true,
                      enabled: !_creating,
                      maxLength: 20,
                      textInputAction: TextInputAction.next,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: folderNameValidator,
                      decoration: const InputDecoration(
                        labelText: "폴더 이름",
                        hintText: "예: 가을 산책",
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contentController,
                      enabled: !_creating,
                      maxLength: 50,
                      minLines: 3,
                      maxLines: 5,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: folderContentValidator,
                      decoration: const InputDecoration(
                        labelText: "폴더 소개",
                        hintText: "예: 주말마다 걸으며 찍은 단풍과 하늘",
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 20),
              child: LoadingButton(label: "만들기", loading: _creating, onPressed: _createFolder),
            ),
          ],
        ),
      ),
    );
  }
}
