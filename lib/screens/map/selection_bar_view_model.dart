import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/google_map/google_map_view_model.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:picto_frontend/utils/popup.dart';

class SelectionBarViewModel extends GetxController {
  // 서버에 보내는 값. 서버가 이 글자만 받으므로 바꾸지 않고, 화면에는 labelOf의 이름으로 보여준다.
  static const sorts = ["조회수순", "좋아요순"];
  static const periods = ["하루", "일주일", "한달", "일년", "전체"];
  static const _labels = {"한달": "한 달", "일년": "1년"};

  static String labelOf(String value) => _labels[value] ?? value;

  final RxString sort = "좋아요순".obs;
  final RxString period = "전체".obs;
  final RxBool isSaving = false.obs;

  void convertFromJson(Map json) {
    sort.value = json["sort"];
    period.value = json["period"];
  }

  Future<void> changeSort(String selected) => _change(selected, period.value);

  Future<void> changePeriod(String selected) => _change(sort.value, selected);

  // 필터를 서버에 저장하고 지도에 반영한다. 저장하지 못하면 이전 값으로 되돌린다.
  // 저장하는 동안 또 바꾸면 되돌릴 값이 서버의 값과 달라지므로, 화면에서 메뉴를 열지 못하게 한다.
  Future<void> _change(String newSort, String newPeriod) async {
    final (oldSort, oldPeriod) = (sort.value, period.value);
    if (newSort == oldSort && newPeriod == oldPeriod) return;
    sort.value = newSort;
    period.value = newPeriod;
    isSaving.value = true;
    final isCurrent = AuthSession().watchLogin();
    try {
      await UserManagerApi().modifyFilter(sort: newSort, period: newPeriod);
    } on DioException catch (e) {
      if (!isCurrent()) return;
      sort.value = oldSort;
      period.value = oldPeriod;
      showErrorPopup(errorMessage(e, "고른 조건을 저장하지 못했습니다."));
      return;
    } finally {
      if (isCurrent()) isSaving.value = false;
    }
    if (isCurrent()) await Get.find<GoogleMapViewModel>().applyFilter();
  }

  // 로그아웃할 때 저장하던 것을 잊는다. 정렬과 기간은 다음에 로그인할 때 새로 받는다.
  void clear() => isSaving.value = false;
}
