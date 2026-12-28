import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';

// 좌표의 주소. 현재 위치를 모르거나 주소를 찾지 못하면 그 사실을 보여준다.
class AddressText extends StatefulWidget {
  const AddressText({super.key, required this.position, required this.style});

  final LatLng? position;
  final TextStyle style;

  @override
  State<AddressText> createState() => _AddressTextState();
}

class _AddressTextState extends State<AddressText> {
  late final Future<String> _address = _getAddress();

  Future<String> _getAddress() async {
    final position = widget.position;
    if (position == null) return "현재 위치를 알 수 없습니다.";
    try {
      return await PhotoStoreApi().getLocation(lat: position.latitude, lng: position.longitude);
    } catch (_) {
      return unknownLocation;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _address,
      builder: (context, snapshot) => snapshot.hasData
          ? Text(snapshot.data!, style: widget.style)
          : CircularProgressIndicator(color: Colors.grey),
    );
  }
}
