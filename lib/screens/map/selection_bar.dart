import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/selection_bar_view_model.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/picto_text_logo.dart';

/// 지도에 보여줄 사진을 고르는 줄: 정렬, 기간, 태그(별도 화면)
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<SelectionBarViewModel>();
    final savedTags = Get.find<TagSelectionViewModel>().savedTags;
    return SafeArea(
      bottom: false,
      minimum: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Material(
          color: Colors.white,
          elevation: 4,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 8),
            child: Row(
              children: [
                const SizedBox(height: 26, child: FittedBox(child: PictoTextLogo())),
                const SizedBox(width: 8),
                // 글자를 크게 키우면 버튼을 옆으로 밀어서 본다.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    heightFactor: 1,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Obx(
                        () => Row(
                          children: [
                            _FilterMenu(
                              tooltip: "정렬",
                              items: SelectionBarViewModel.sorts,
                              selected: viewModel.sort.value,
                              onSelected: viewModel.changeSort,
                            ),
                            _FilterMenu(
                              tooltip: "기간",
                              items: SelectionBarViewModel.periods,
                              selected: viewModel.period.value,
                              onSelected: viewModel.changePeriod,
                            ),
                            Tooltip(
                              message: "태그 고르기",
                              child: InkWell(
                                onTap: () => Get.toNamed('/tag'),
                                borderRadius: PictoRadius.large,
                                child: _FilterLabel("태그 ${savedTags.length}"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required this.tooltip,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final String tooltip;
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tooltip,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      borderRadius: PictoRadius.large,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem(
            value: item,
            child: _FilterMenuItem(label: item, selected: item == selected),
          ),
      ],
      child: _FilterLabel(selected),
    );
  }
}

class _FilterMenuItem extends StatelessWidget {
  const _FilterMenuItem({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: selected
                  ? const TextStyle(color: PictoColors.primary, fontWeight: FontWeight.w700)
                  : null,
            ),
          ),
          if (selected) const Icon(Icons.check, size: 20, color: PictoColors.primary),
        ],
      ),
    );
  }
}

// 지금 고른 값과 누르면 바꿀 수 있다는 표시
class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down, size: 18, color: PictoColors.subInk),
          ],
        ),
      ),
    );
  }
}
