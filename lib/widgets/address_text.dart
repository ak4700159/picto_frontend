import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';

/// 좌표의 주소. 현재 위치를 모르거나 주소를 찾지 못하면 그 사실을 보여준다.
class AddressText extends StatefulWidget {
  const AddressText({super.key, required this.position, this.style});

  final LatLng? position;
  final TextStyle? style;

  @override
  State<AddressText> createState() => _AddressTextState();
}

class _AddressTextState extends State<AddressText> {
  late final Future<String> _address = _getAddress();

  Future<String> _getAddress() async {
    final position = widget.position;
    if (position == null) return "현재 위치를 알 수 없어요. 위치 권한을 확인해주세요.";
    try {
      return await PhotoStoreApi().getLocation(lat: position.latitude, lng: position.longitude);
    } catch (_) {
      return unknownLocation;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    return FutureBuilder(
      future: _address,
      builder: (context, snapshot) => switch (snapshot.data) {
        final address? => Text(address, style: style),
        null => Text("주소를 찾는 중이에요", style: style.copyWith(color: PictoColors.subInk)),
      },
    );
  }
}
