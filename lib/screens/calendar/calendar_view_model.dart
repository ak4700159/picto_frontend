import 'dart:collection';

import 'package:get/get.dart';
import 'package:picto_frontend/screens/calendar/calendar_event.dart';
import 'package:picto_frontend/screens/folder/folder_view_model.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarViewModel extends GetxController {
  static final DateTime firstDay = DateTime(2001, 1, 1);
  static final DateTime lastDay = DateTime(DateTime.now().year + 1, 12, 31);

  // 날짜 -> 그날 저장한 사진. 오래된 순서
  final Rx<LinkedHashMap<DateTime, List<CalendarEvent>>> _events = Rx(_emptyEvents());

  // 선택한 날짜의 사진
  final RxList<CalendarEvent> selectedEvents = <CalendarEvent>[].obs;

  final Rx<DateTime> focusedDay = DateTime.now().obs;

  // 처음에는 오늘을 선택한다. 기간을 선택하면 null
  final Rxn<DateTime> selectedDay = Rxn(normalizeDate(DateTime.now()));
  final Rxn<DateTime> rangeStart = Rxn();
  final Rxn<DateTime> rangeEnd = Rxn();

  // 날짜를 길게 누르면 기간을 고를 수 있다.
  final Rx<RangeSelectionMode> rangeSelectionMode = RangeSelectionMode.toggledOff.obs;

  static LinkedHashMap<DateTime, List<CalendarEvent>> _emptyEvents() => LinkedHashMap(
        equals: isSameDay,
        hashCode: (day) => day.day * 1000000 + day.month * 10000 + day.year,
      );

  Map<DateTime, List<CalendarEvent>> get eventsByDay => _events.value;

  // 모든 폴더의 사진을 날짜별로 묶는다.
  Future<void> loadEvents() async {
    final latest = await Get.find<FolderViewModel>().convertCalendarEvent()
      ..sort((a, b) => a.uploadTime.compareTo(b.uploadTime));
    final events = _emptyEvents();
    for (final event in latest) {
      final day = DateTime.fromMillisecondsSinceEpoch(event.uploadTime);
      events.putIfAbsent(day, () => []).add(event);
    }
    _events.value = events;
    _updateSelectedEvents();
  }

  // 날짜 하나를 선택
  void onDaySelected(DateTime newSelectedDay, DateTime newFocusedDay) {
    selectedDay.value = newSelectedDay;
    focusedDay.value = newFocusedDay;
    rangeStart.value = null;
    rangeEnd.value = null;
    rangeSelectionMode.value = RangeSelectionMode.toggledOff;
    _updateSelectedEvents();
  }

  // 기간을 선택
  void onRangeSelected(DateTime? start, DateTime? end, DateTime newFocusedDay) {
    selectedDay.value = null;
    focusedDay.value = newFocusedDay;
    rangeStart.value = start;
    rangeEnd.value = end;
    // 끝나는 날까지 고르면 다시 하루씩 고르는 상태로 돌아간다.
    rangeSelectionMode.value =
        end == null ? RangeSelectionMode.toggledOn : RangeSelectionMode.toggledOff;
    _updateSelectedEvents();
  }

  void _updateSelectedEvents() {
    final start = rangeStart.value ?? selectedDay.value;
    if (start == null) {
      selectedEvents.clear();
      return;
    }
    final end = rangeEnd.value ?? start;
    selectedEvents.assignAll([
      for (int i = 0; i <= end.difference(start).inDays; i++)
        ...?eventsByDay[DateTime.utc(start.year, start.month, start.day + i)],
    ]);
  }

  // 로그아웃하면 이전 계정의 사진을 비우고 오늘로 돌아간다.
  void clear() {
    _events.value = _emptyEvents();
    onDaySelected(normalizeDate(DateTime.now()), DateTime.now());
  }

  // 삭제한 사진을 캘린더에서 뺀다.
  void removePhoto(int photoId) {
    for (final events in _events.value.values) {
      events.removeWhere((event) => event.photoId == photoId);
    }
    _events.refresh();
    _updateSelectedEvents();
  }
}
