import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/map/tag/tag_selection_view_model.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/popup.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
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
                  child: ListView(
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 0),
                        child: _TagField(),
                      ),
                      const SectionTitle("고른 태그"),
                      _TagChips(tags: viewModel.selectedTags.toList()),
                      const SizedBox(height: 24),
                    ],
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

class _TagField extends StatelessWidget {
  const _TagField();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<TagSelectionViewModel>();
    return Form(
      key: viewModel.formKey,
      child: TextFormField(
        controller: viewModel.textController,
        textInputAction: TextInputAction.done,
        // 태그를 이어서 입력할 수 있도록 키보드를 그대로 둔다.
        onEditingComplete: viewModel.submitTag,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          labelText: "태그 입력",
          hintText: "예: 고양이",
          suffixIcon: IconButton(
            tooltip: "태그 더하기",
            icon: const Icon(Icons.add_circle, color: PictoColors.primary),
            onPressed: viewModel.submitTag,
          ),
        ),
        validator: (input) {
          final tag = input?.trim() ?? "";
          if (tag.isEmpty) return "태그를 입력해주세요.";
          if (tag.length > 10) return "태그는 10자까지 입력할 수 있습니다.";
          if (viewModel.selectedTags.contains(tag)) return "이미 고른 태그입니다.";
          return null;
        },
      ),
    );
  }
}

class _TagChips extends StatelessWidget {
  const _TagChips({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return const EmptyView(
        icon: Icons.tag,
        title: "고른 태그가 없어요",
        message: "태그가 없으면 다른 사람의 사진이 지도에 보이지 않아요.",
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final tag in tags)
                Chip(
                  label: Text(tag),
                  labelStyle: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: PictoColors.primary, fontWeight: FontWeight.w700),
                  backgroundColor: PictoColors.primaryTint,
                  deleteIcon: const Icon(Icons.close, size: 18),
                  deleteIconColor: PictoColors.primary,
                  deleteButtonTooltipMessage: "$tag 빼기",
                  onDeleted: () => Get.find<TagSelectionViewModel>().removeTag(tag),
                ),
            ],
          ),
          Text(
            "이 태그가 붙은 사진만 지도에 보여요. 내 사진과 폴더 사진은 태그와 상관없이 보여요.",
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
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
                      viewModel.isChanged ? "저장하면 지도에 반영돼요" : "바뀐 내용이 없어요",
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
                  onPressed: viewModel.isChanged ? viewModel.saveTags : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
