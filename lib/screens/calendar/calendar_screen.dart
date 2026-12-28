import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:picto_frontend/screens/calendar/calendar_event_tile.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/screens/calendar/picto_calendar.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/widgets/empty_view.dart';
import 'package:picto_frontend/widgets/loading_view.dart';
import 'package:picto_frontend/widgets/section_title.dart';
import 'package:table_calendar/table_calendar.dart' show RangeSelectionMode;

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _viewModel = Get.find<CalendarViewModel>();
  late Future<void> _loading = _viewModel.loadEvents();

  void _retry() {
    setState(() {
      _loading = _viewModel.loadEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("캘린더")),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: PictoCalendar()),
          const SliverToBoxAdapter(child: _RangeHint()),
          const SliverToBoxAdapter(child: Divider()),
          FutureBuilder(
            future: _loading,
            builder: (context, snapshot) {
              // 다시 시도하는 동안에는 snapshot에 지난 오류가 남아 있다.
              if (snapshot.connectionState == ConnectionState.waiting &&
                  _viewModel.eventsByDay.isEmpty) {
                return const SliverToBoxAdapter(child: LoadingView());
              }
              if (snapshot.hasError) {
                return SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.cloud_off_outlined,
                    title: "사진을 불러오지 못했어요",
                    message: "네트워크 연결을 확인하고 다시 시도해주세요.",
                    action: OutlinedButton(onPressed: _retry, child: const Text("다시 시도")),
                  ),
                );
              }
              return const _SelectedPhotos();
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
        ],
      ),
    );
  }
}

class _RangeHint extends StatelessWidget {
  const _RangeHint();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<CalendarViewModel>();
    return Obx(() {
      final choosingEnd = viewModel.rangeSelectionMode.value == RangeSelectionMode.toggledOn;
      return Padding(
        padding: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 16,
              color: choosingEnd ? PictoColors.primary : PictoColors.subInk,
            ),
            Flexible(
              child: Text(
                choosingEnd ? "기간이 끝나는 날을 눌러주세요" : "날짜를 길게 누르면 기간을 고를 수 있어요",
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: choosingEnd ? PictoColors.primary : null),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// 고른 날이나 기간의 사진 목록
class _SelectedPhotos extends StatelessWidget {
  const _SelectedPhotos();

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<CalendarViewModel>();
    return Obx(() {
      final events = viewModel.selectedEvents.toList();
      final end = viewModel.rangeEnd.value;
      final start =
          viewModel.rangeStart.value ?? viewModel.selectedDay.value ?? viewModel.focusedDay.value;
      final title = end == null
          ? _formatDay(start, withWeekday: true)
          : "${_formatDay(start)} ~ ${_formatDay(end)}";
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(child: SectionTitle(title, count: events.length)),
          if (events.isEmpty)
            SliverToBoxAdapter(
              child: EmptyView(
                icon: Icons.photo_library_outlined,
                title: end == null ? "이날 올린 사진이 없어요" : "이 기간에 올린 사진이 없어요",
                message: "달력에 사진이 보이는 날을 눌러 보세요.",
              ),
            )
          else
            SliverList.builder(
              itemCount: events.length,
              itemBuilder: (context, index) => CalendarEventTile(
                key: ValueKey(events[index].photoId),
                event: events[index],
                showsDate: end != null,
              ),
            ),
        ],
      );
    });
  }

  // 올해가 아니면 연도를 붙인다.
  String _formatDay(DateTime day, {bool withWeekday = false}) {
    final year = day.year == DateTime.now().year ? '' : 'y년 ';
    return DateFormat('${year}M월 d일${withWeekday ? ' EEEE' : ''}', 'ko_KR').format(day);
  }
}
