import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/screens/map/selection_bar_view_model.dart';
import 'package:picto_frontend/widgets/picto_text_logo.dart';

// 필터 선택 : [좋아요순/조회수순] + [하루/일주일/한달/일년/전체] + 태그(별도 화면)
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<SelectionBarViewModel>();
    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      height: MediaQuery.sizeOf(context).height * 0.08,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            PictoTextLogo(),
            Spacer(),
            Padding(
              padding: const EdgeInsets.all(3.0),
              child: Obx(() => _getDropDownButton(
                    context: context,
                    items: SelectionBarViewModel.sorts,
                    selected: viewModel.sort.value,
                    onChanged: viewModel.changeSort,
                  )),
            ),
            Padding(
              padding: const EdgeInsets.all(3.0),
              child: Obx(() => _getDropDownButton(
                    context: context,
                    items: SelectionBarViewModel.periods,
                    selected: viewModel.period.value,
                    onChanged: viewModel.changePeriod,
                  )),
            ),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.04,
              width: MediaQuery.sizeOf(context).height * 0.04,
              child: _getTagFloatingButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getDropDownButton({
    required BuildContext context,
    required List<String> items,
    required String selected,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonHideUnderline(
      child: DropdownButton2<String>(
        // 메뉴 아이템 생성
        items: items
            .map((item) => DropdownMenuItem(
                  value: item,
                  child: Center(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontFamily: "NotoSansKR",
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ))
            .toList(),
        onChanged: onChanged,
        value: selected,
        // 버튼 스타일
        buttonStyleData: ButtonStyleData(
          height: MediaQuery.sizeOf(context).height * 0.05,
          decoration: BoxDecoration(
            color: AppConfig.backgroundColor,
            borderRadius: BorderRadius.circular(40),
            boxShadow: <BoxShadow>[BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.57), blurRadius: 5)],
          ),
        ),
        dropdownStyleData: DropdownStyleData(
          padding: EdgeInsets.all(0),
          decoration: BoxDecoration(
            color: AppConfig.backgroundColor,
            borderRadius: BorderRadius.circular(10),
            boxShadow: <BoxShadow>[BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.57), blurRadius: 5)],
          ),
        ),
        iconStyleData: IconStyleData(iconSize: 0.0),
        alignment: AlignmentDirectional.center,
      ),
    );
  }

  FloatingActionButton _getTagFloatingButton() {
    return FloatingActionButton(
      heroTag: "tag",
      onPressed: () => Get.toNamed('/tag'),
      backgroundColor: AppConfig.backgroundColor,
      child: Icon(Icons.tag),
    );
  }
}
