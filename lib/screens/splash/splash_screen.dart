import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/splash/splash_view_model.dart';
import 'package:picto_frontend/widgets/picto_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final splashController = Get.find<SplashViewModel>();
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PictoLogo(
              scale: 1,
              fontSize: 30,
            ),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.03,
              child: Obx(
                () => AnimatedTextKit(
                  // 문구가 바뀌면 새 문구로 다시 시작한다.
                  key: ValueKey(splashController.statusMsg.value),
                  animatedTexts: [
                    FadeAnimatedText(
                      splashController.statusMsg.value,
                      duration: Duration(seconds: AppConfig.stopScreenSec),
                      textStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                  repeatForever: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
