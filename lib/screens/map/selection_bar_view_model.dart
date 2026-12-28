import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class SelectionBarViewModel extends GetxController {
  static const sorts = ["조회수순", "좋아요순"];
  static const periods = ["하루", "일주일", "한달", "일년", "전체"];

  final RxString sort = "좋아요순".obs;
  final RxString period = "전체".obs;

  void convertFromJson(Map json) {
    sort.value = json["sort"];
    period.value = json["period"];
  }

  Future<void> changeSort(String? selected) => _change(selected ?? sort.value, period.value);

  Future<void> changePeriod(String? selected) => _change(sort.value, selected ?? period.value);

  // 필터를 서버에 저장하고 지도에 반영한다. 저장하지 못하면 이전 값으로 되돌린다.
  Future<void> _change(String newSort, String newPeriod) async {
    final (oldSort, oldPeriod) = (sort.value, period.value);
    if (newSort == oldSort && newPeriod == oldPeriod) return;
    sort.value = newSort;
    period.value = newPeriod;
    try {
      await UserManagerApi().modifyFilter(sort: newSort, period: newPeriod);
      await Get.find<GoogleMapViewModel>().applyFilter();
    } on DioException catch (e) {
      sort.value = oldSort;
      period.value = oldPeriod;
      showErrorPopup(errorMessage(e, "필터를 저장하지 못했습니다."));
    }
  }
}
