import 'dart:typed_data';

class ComfyuiResponse {
  final Uint8List original;
  final Uint8List result;

  ComfyuiResponse({required this.original, required this.result});
}
