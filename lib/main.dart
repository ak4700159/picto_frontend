import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:path_provider/path_provider.dart' show getApplicationDocumentsDirectory;
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/models/chatbot_msg.dart';
import 'package:picto_frontend/models/chatbot_room.dart';
import 'package:picto_frontend/models/comfyui_result_photo.dart';
import 'package:picto_frontend/models/photo_data.dart';
import 'package:picto_frontend/page_router.dart';
import 'package:picto_frontend/push_notification.dart';
import 'package:picto_frontend/screens/login/login_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 환경 설정 파일 로드
  await dotenv.load(fileName: ".env");
  await PushNotification.init();
  await _initHive();
  // 달력 지역화
  await initializeDateFormatting();
  AuthInterceptor.onSessionExpired = _onSessionExpired;

  // 상단 상태바, 하단 네비게이션 바 설정
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const Picto());
}

// 챗봇 대화와 사진 편집 결과를 저장하는 기기 안의 데이터베이스
Future<void> _initHive() async {
  final directory = await getApplicationDocumentsDirectory();
  Hive
    ..init(directory.path)
    ..registerAdapter(ChatbotRoomAdapter())
    ..registerAdapter(PhotoDataAdapter())
    ..registerAdapter(ChatbotMsgAdapter())
    ..registerAdapter(ComfyuiResultPhotoAdapter())
    ..registerAdapter(ComfyuiPhotoTypeAdapter())
    ..registerAdapter(ChatbotStatusAdapter());
}

// 로그인한 지 오래되어 다시 로그인해야 할 때
void _onSessionExpired() {
  Get.find<LoginViewModel>().leaveApp();
  showErrorPopup("로그인이 만료되었습니다. 다시 로그인해주세요.");
}

class Picto extends StatelessWidget {
  const Picto({super.key});

  @override
  Widget build(BuildContext context) {
    // GetX 컨트롤러 등록
    AppConfig.enrollGetxController();
    return GetMaterialApp(
      title: 'PICTO APP',
      theme: PictoThemeData.init(),
      getPages: PageRouter.getPages(),
      initialRoute: '/splash',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
    );
  }
}
