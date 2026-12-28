import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/models/photo_tag.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/close_screen.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/loading_button.dart';
import 'package:picto_frontend/widgets/section_title.dart';

/// 지도에 보여줄 사진의 태그를 고르는 화면
class TagSelectionScreen extends StatelessWidget {
  const TagSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<TagSelectionViewModel>();
    return Obx(
      () => PopScope(
        canPop: !viewModel.isChanged,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) {
            viewModel.reset();
            return;
          }
          // 저장이 끝나면 저절로 닫힌다.
          if (viewModel.isSaving.value) return;
          showConfirmDialog(
            title: "저장하지 않고 나갈까요?",
            message: "바꾼 태그가 사라져요.",
            confirmText: "나가기",
            onConfirm: Get.back,
          );
        },
        child: Scaffold(
          appBar: AppBar(title: const Text("태그 고르기")),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  // 저장을 누른 뒤에 고른 태그는 저장되지 않으므로, 끝날 때까지 고르지 못하게 한다.
                  child: AbsorbPointer(
                    absorbing: viewModel.isSaving.value,
                    child: ListView(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                          child: Text(
                            "고른 태그의 사진만 지도에 보여요. 내 사진과 폴더 사진은 태그와 상관없이 보여요.",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        for (final MapEntry(key: title, value: tags) in photoTags.entries)
                          _TagGroup(title: title, tags: tags),
                        _TagGroup(title: "그 밖의 사진", tags: viewModel.otherTags),
                      ],
                    ),
                  ),
                ),
                const _SaveBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 고를 수 있는 태그 묶음
class _TagGroup extends StatelessWidget {
  const _TagGroup({required this.title, required this.tags});

  final String title;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<TagSelectionViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 오른쪽 버튼이 없는 묶음도 제목 아래 간격이 같게 높이를 맞춘다.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: SectionTitle(
            title,
            padding: const EdgeInsets.fromLTRB(pagePadding, 12, 8, 0),
            trailing: tags.length < 2
                ? null
                : Obx(
                    () => TextButton(
                      onPressed: () => viewModel.toggleAll(tags),
                      child: Text(viewModel.selectedTags.containsAll(tags) ? "모두 빼기" : "모두 고르기"),
                    ),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: pagePadding),
          child: Obx(
            () => Wrap(
              spacing: 8,
              children: [
                for (final tag in tags)
                  _TagChip(
                    tag: tag,
                    selected: viewModel.selectedTags.contains(tag),
                    onTap: () => viewModel.toggle(tag),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.tag, required this.selected, required this.onTap});

  final String tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(tagLabel(tag)),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected ? Colors.white : PictoColors.ink,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<TagSelectionViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: PictoColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 12),
        child: Obx(
          () => Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("태그 ${viewModel.selectedTags.length}개", style: textTheme.titleSmall),
                    Text(
                      viewModel.selectedTags.isEmpty
                          ? "다른 사람의 사진이 보이지 않아요"
                          : viewModel.isChanged
                              ? "저장하면 지도에 반영돼요"
                              : "바뀐 내용이 없어요",
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 140,
                child: LoadingButton(
                  label: "저장",
                  loading: viewModel.isSaving.value,
                  onPressed: viewModel.isChanged
                      ? () async {
                          final saved = await viewModel.saveTags();
                          if (saved && context.mounted) closeScreen(context);
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
