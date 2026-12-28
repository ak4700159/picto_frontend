import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/widgets/user_avatar.dart';

// 날짜 버블인지 확인할 것
class ChatBubble extends StatelessWidget {
  final ChatMsg msg;
  final folderViewModel = Get.find<FolderViewModel>();

  ChatBubble({super.key, required this.msg});

  @override
  Widget build(BuildContext context) {
    final isMe = UserManagerApi().ownerId == msg.userId;
    return isMe ? _getMyChat(msg) : _getOtherChat(msg, context);
  }

  Widget _getMyChat(ChatMsg msg) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            formatDate(msg.sendDatetime).substring("0000-00-00".length),
            style: TextStyle(fontSize: 10, color: Colors.grey, fontFamily: "NotoSansKR"),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: PictoColors.primary,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(8),
              topLeft: Radius.circular(15),
              bottomLeft: Radius.circular(15),
              bottomRight: Radius.circular(15),
            ),
          ),
          child: Text(
            msg.content,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _getOtherChat(ChatMsg msg, BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              UserAvatar(
                userId: msg.userId,
                photoId: folderViewModel.currentFolder.value?.getUser(msg.userId)?.profilePhotoId,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.accountName,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  fontFamily: "NotoSansKR",
                  fontWeight: FontWeight.w300,
                ),
              ),
              Row(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(15),
                        topLeft: Radius.circular(8),
                        bottomLeft: Radius.circular(15),
                        bottomRight: Radius.circular(15),
                      ),
                    ),
                    child: Text(
                      msg.content,
                      style: TextStyle(
                        fontSize: 12,
                        color: PictoColors.primary,
                        fontFamily: "NotoSansKR",
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      formatDate(msg.sendDatetime).substring("0000-00-00".length),
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                        fontFamily: "NotoSansKR",
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
