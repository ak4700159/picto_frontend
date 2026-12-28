import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/utils/popup.dart';

import 'folder_chat_bubble.dart';

class FolderChatScreen extends StatelessWidget {
  FolderChatScreen({super.key});

  final TextEditingController _controller = TextEditingController();
  final folderViewModel = Get.find<FolderViewModel>();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus(); // 외부 터치 시 키보드 내림
      },
      child: Obx(
        () => folderViewModel.isChatLoading.value
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Column(
                      children: [
                        const Text(
                          "채팅을 불러오는 중입니다.",
                          style: TextStyle(
                            fontFamily: "NotoSansKR",
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.grey,
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: Obx(() {
                      final messages = folderViewModel.currentMsgList.reversed.toList();
                      return ListView.builder(
                        controller: folderViewModel.chatScrollController,
                        reverse: true,
                        padding: const EdgeInsets.all(10),
                        itemCount: messages.length,
                        itemBuilder: (context, index) => ChatBubble(msg: messages[index]),
                      );
                    }),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            keyboardType: TextInputType.multiline,
                            controller: _controller,
                            minLines: 1,
                            maxLines: 10,
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.all(9),
                              isDense: true,
                              fillColor: Colors.grey.shade300,
                              filled: true,
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                                fontFamily: "NotoSansKR",
                                fontWeight: FontWeight.w600,
                              ),
                              hintText: "메시지 입력",
                              border: OutlineInputBorder(
                                borderSide: BorderSide.none,
                                gapPadding: 0,
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send, color: PictoColors.primary),
                          onPressed: _send,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // 보낸 메시지는 서버를 거쳐 다시 받을 때 화면에 나온다.
  void _send() {
    final content = _controller.text.trim();
    if (content.isEmpty) return;
    if (content.length > 500) {
      showErrorPopup("메시지는 500자까지 보낼 수 있습니다.");
    } else if (folderViewModel.sendChatMsg(content)) {
      _controller.clear();
    } else {
      showErrorPopup("채팅 서버에 연결되어 있지 않습니다. 잠시 후 다시 보내주세요.");
    }
  }
}
