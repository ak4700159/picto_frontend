import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/comfyui/comfyui_view_model.dart';

/// 편집한 사진을 크게 보고 저장한다.
class PhotoComfyuiScreen extends StatelessWidget {
  PhotoComfyuiScreen({super.key});

  final Uint8List data = Get.arguments["data"];

  // 화질을 높인 사진이 기기가 그릴 수 있는 크기를 넘지 않게 한다.
  static const _maxPixels = 4096;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.download),
            label: const Text("저장"),
            onPressed: () => Get.find<ComfyuiViewModel>().saveToGallery(data),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 4,
          child: SizedBox.expand(
            child: Image(
              image: ResizeImage(
                MemoryImage(data),
                width: _maxPixels,
                height: _maxPixels,
                policy: ResizeImagePolicy.fit,
              ),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Text(
                  "사진을 불러오지 못했어요.",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
