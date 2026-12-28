import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/bot/chatbot_room_tile.dart';
import 'package:picto_frontend/screens/bot/chatbot_view_model.dart';
import 'package:picto_frontend/screens/main_frame.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/section_title.dart';

class ChatbotListScreen extends StatelessWidget {
  const ChatbotListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<ChatbotViewModel>();
    return Obx(() {
      final empty = viewModel.chatbotRooms.isEmpty;
      final deleting = viewModel.isDelete.value;
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          titleSpacing: pagePadding,
          title: Text(deleting ? "대화 삭제" : "픽토리"),
          actions: [
            if (deleting)
              TextButton(onPressed: viewModel.isDelete.toggle, child: const Text("완료"))
            else if (!empty)
              IconButton(
                tooltip: "대화 삭제",
                icon: const Icon(Icons.delete_outline),
                onPressed: viewModel.isDelete.toggle,
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: empty ? const _FirstVisit() : const _RoomList(),
        floatingActionButton: empty || deleting
            ? null
            : Padding(
                padding: const EdgeInsets.only(bottom: bottomBarHeight),
                child: FloatingActionButton.extended(
                  heroTag: "chatbot-room",
                  shape: const StadiumBorder(),
                  onPressed: viewModel.startChat,
                  icon: const Icon(Icons.add),
                  label: const Text("새 대화"),
                ),
              ),
      );
    });
  }
}

class _RoomList extends StatelessWidget {
  const _RoomList();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final rooms = Get.find<ChatbotViewModel>().groupChatbotRoomsByMonth();
      return CustomScrollView(
        slivers: [
          for (final MapEntry(key: month, value: rooms) in rooms.entries) ...[
            SliverToBoxAdapter(
              child: SectionTitle(
                month,
                padding: const EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 4),
              ),
            ),
            SliverList.builder(
              itemCount: rooms.length,
              itemBuilder: (context, index) => ChatbotRoomTile(room: rooms[index]),
            ),
          ],
          // 새 대화 버튼이 마지막 방을 가리지 않게 한다.
          const SliverPadding(padding: EdgeInsets.only(bottom: bottomBarHeight + 96)),
        ],
      );
    });
  }
}

// 대화한 적이 없을 때. 픽토리가 할 수 있는 일을 알려준다.
class _FirstVisit extends StatelessWidget {
  const _FirstVisit();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pagePadding, 16, pagePadding, bottomBarHeight + 40),
        child: Column(
          children: [
            Image.asset('assets/images/pictory_color.png', width: 112),
            const SizedBox(height: 20),
            Text(
              "사진 친구 픽토리예요",
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              "사진을 보내거나 궁금한 것을 물어보세요.",
              style: textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const _Feature(
              icon: Icons.auto_awesome_outlined,
              title: "사진 평가",
              message: "구도와 색감, 분위기를 살펴보고 촬영 가이드를 알려줘요.",
            ),
            const _Feature(
              icon: Icons.compare_outlined,
              title: "사진 비교",
              message: "두 사진의 좋은 점과 아쉬운 점을 견줘 봐요.",
            ),
            const _Feature(
              icon: Icons.image_search_outlined,
              title: "사진 찾기",
              message: "원하는 느낌이나 장소의 사진을 찾아줘요.",
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: Get.find<ChatbotViewModel>().startChat,
                child: const Text("대화 시작하기"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 16,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: PictoColors.surface,
            child: Icon(icon, size: 22, color: PictoColors.subInk),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                Text(message, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
