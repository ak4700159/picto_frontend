import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/screens/calendar/calendar_view_model.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/theme.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:picto_frontend/widgets/photo_thumbnail.dart';
import 'package:table_calendar/table_calendar.dart';

/// 사진이 있는 날에 그날의 사진을 보여주는 월 달력
class PictoCalendar extends StatelessWidget {
  const PictoCalendar({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Get.find<CalendarViewModel>();
    final textTheme = Theme.of(context).textTheme;
    // 칸의 크기가 정해져 있어, 글자를 크게 해도 날짜와 개수가 겹치지 않을 만큼만 키운다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Obx(() {
        // 달력은 칸을 나중에 그리므로, 바뀔 때 다시 그리려면 여기에서 미리 읽어야 한다.
        final events = viewModel.eventsByDay;
        final selectedDay = viewModel.selectedDay.value;
        final rangeStart = viewModel.rangeStart.value;
        final rangeEnd = viewModel.rangeEnd.value;
        return TableCalendar<CalendarEvent>(
          locale: 'ko_KR',
          firstDay: CalendarViewModel.firstDay,
          lastDay: CalendarViewModel.lastDay,
          focusedDay: viewModel.focusedDay.value,
          // 위아래로 끌면 달력과 아래 목록이 함께 스크롤된다.
          availableGestures: AvailableGestures.horizontalSwipe,
          rowHeight: 56,
          daysOfWeekHeight: 32,
          headerStyle: HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
            titleTextStyle: textTheme.titleMedium!,
            leftChevronIcon: const Icon(Icons.chevron_left, semanticLabel: "이전 달"),
            rightChevronIcon: const Icon(Icons.chevron_right, semanticLabel: "다음 달"),
          ),
          calendarStyle: const CalendarStyle(
            outsideDaysVisible: false,
            cellMargin: EdgeInsets.all(6),
            rangeHighlightColor: PictoColors.primaryTint,
            tablePadding: EdgeInsets.symmetric(horizontal: 12),
          ),
          selectedDayPredicate: (day) => isSameDay(selectedDay, day),
          rangeStartDay: rangeStart,
          rangeEndDay: rangeEnd,
          rangeSelectionMode: viewModel.rangeSelectionMode.value,
          eventLoader: (day) => events[day] ?? [],
          calendarBuilders: CalendarBuilders(
            dowBuilder: (context, day) => Center(
              child: Text(getKoreanWeekday(day.weekday), style: textTheme.bodySmall),
            ),
            prioritizedBuilder: (context, day, _) => _DayCell(
              day: day,
              photoId: events[day]?.lastOrNull?.photoId,
              isSelected: isSameDay(day, selectedDay) ||
                  isSameDay(day, rangeStart) ||
                  isSameDay(day, rangeEnd),
            ),
            markerBuilder: (context, day, events) =>
                events.length > 1 ? _CountBadge(count: events.length) : const SizedBox.shrink(),
          ),
          onDaySelected: viewModel.onDaySelected,
          onRangeSelected: viewModel.onRangeSelected,
          onPageChanged: (day) => viewModel.focusedDay.value = day,
        );
      }),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.photoId, required this.isSelected});

  final DateTime day;

  // 그날 마지막으로 올린 사진. 없으면 null
  final int? photoId;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final isToday = isSameDay(day, DateTime.now());
    final hasPhoto = photoId != null;
    return Center(
      child: SizedBox.square(
        dimension: 44,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            if (hasPhoto)
              PhotoThumbnail(
                photoId: photoId!,
                size: PhotoSize.avatar,
                borderRadius: PictoRadius.medium,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: PictoRadius.medium,
                color: switch ((hasPhoto, isSelected)) {
                  // 사진 위의 날짜가 잘 보이도록 어둡게 덮는다.
                  (true, _) => Colors.black38,
                  (false, true) => PictoColors.primary,
                  (false, false) => isToday ? PictoColors.primaryTint : null,
                },
                border: hasPhoto && isSelected
                    ? Border.all(color: PictoColors.primary, width: 3)
                    : null,
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: hasPhoto || isSelected
                            ? Colors.white
                            : isToday
                                ? PictoColors.primary
                                : null,
                        fontWeight: hasPhoto || isSelected || isToday ? null : FontWeight.w400,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 그날 올린 사진의 수
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: PictoRadius.small,
          border: Border.all(color: PictoColors.line),
        ),
        child: Text(
          '$count',
          semanticsLabel: "사진 $count장",
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: PictoColors.ink),
        ),
      ),
    );
  }
}
