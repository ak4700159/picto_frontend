import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:picto_frontend/config/app_config.dart';
import 'package:picto_frontend/utils/functions.dart';
import 'package:table_calendar/table_calendar.dart';

import 'calendar_view_model.dart';

class PictoCalendar extends StatefulWidget {
  const PictoCalendar({super.key});

  @override
  State<PictoCalendar> createState() => _PictoCalendarState();
}

class _PictoCalendarState extends State<PictoCalendar> {
  final calendarViewModel = Get.find<CalendarViewModel>();
  late final Future<void> _loading = calendarViewModel.loadEvents();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width * 0.2,
                    height: MediaQuery.sizeOf(context).width * 0.2,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppConfig.mainColor,
                          strokeWidth: 1.3,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    "캘린더 로딩 중",
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontFamily: "NotoSansKR",
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(
                    height: MediaQuery.sizeOf(context).width * 0.2,
                  )
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  "캘린더를 불러오지 못했습니다.",
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontFamily: "NotoSansKR",
                    fontSize: 16,
                    color: Colors.red,
                  ),
                ),
              ),
            );
          }

          return Obx(() => TableCalendar(
                locale: 'ko_KR',
                firstDay: CalendarViewModel.firstDay,
                focusedDay: calendarViewModel.focusedDay.value,
                lastDay: CalendarViewModel.lastDay,
                daysOfWeekHeight: 30,
                headerStyle: _getCalendarHeaderStyle(),
                // 선택 마커가 결정되기 전 동일한 마커인지 검증
                selectedDayPredicate: (day) => isSameDay(calendarViewModel.selectedDay.value, day),
                rangeStartDay: calendarViewModel.rangeStart.value,
                rangeEndDay: calendarViewModel.rangeEnd.value,
                rangeSelectionMode: calendarViewModel.rangeSelectionMode.value,
                eventLoader: calendarViewModel.getEventsForDay,
                // 캘린더 스타일
                calendarStyle: _getCalendarStyle(),
                // 캘린더 내부 빌더 설정
                calendarBuilders: _getCalendarBuilders(),
                onDaySelected: calendarViewModel.onDaySelected,
                onRangeSelected: calendarViewModel.onRangeSelected,
              ));
        });
  }

  HeaderStyle _getCalendarHeaderStyle() {
    return HeaderStyle(
      headerPadding: const EdgeInsets.symmetric(vertical: 2.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        color: Colors.grey.shade100,
      ),
      titleCentered: true,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontFamily: "NotoSansKR",
        fontWeight: FontWeight.w700,
        color: AppConfig.mainColor,
      ),
      formatButtonVisible: false,
    );
  }

  CalendarStyle _getCalendarStyle() {
    return CalendarStyle(
      selectedDecoration: BoxDecoration(
        color: AppConfig.mainColor,
        shape: BoxShape.circle,
      ),
      rangeStartDecoration: BoxDecoration(
        color: AppConfig.mainColor,
        shape: BoxShape.circle,
      ),
      rangeEndDecoration: BoxDecoration(
        color: AppConfig.mainColor,
        shape: BoxShape.circle,
      ),
      rangeHighlightColor: Color.fromRGBO(238, 227, 253, 0.8),
      tableBorder: TableBorder(
        horizontalInside: BorderSide(
          color: Colors.grey.shade200,
        ),
        verticalInside: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),
      cellMargin: const EdgeInsets.all(13.0),
      markerDecoration: BoxDecoration(color: AppConfig.mainColor),
    );
  }

  CalendarBuilders _getCalendarBuilders() {
    return CalendarBuilders(
      markerBuilder: (context, day, events) {
        Color color = Colors.grey;
        FontWeight fontWeight = FontWeight.w300;
        if (events.isNotEmpty) {
          color = Colors.black;
          fontWeight = FontWeight.w500;
        }

        if (events.length > 5) {
          color = Colors.red;
          fontWeight = FontWeight.w600;
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              margin: EdgeInsets.all(4),
              padding: EdgeInsets.all(2),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey, width: 0.5)),
              child: Text("${events.length}",
                  style: TextStyle(
                    color: color,
                    fontWeight: fontWeight,
                    fontFamily: "NotoSansKR",
                    fontSize: 9,
                  )),
            ),
          ],
        );
      },
      dowBuilder: (context, day) {
        return Center(
          child: Text(
            getKoreanWeekday(day.weekday),
            style: TextStyle(
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.w500,
              color: switch (day.weekday) {
                DateTime.saturday => Colors.blue,
                DateTime.sunday => Colors.red,
                _ => null,
              },
            ),
          ),
        );
      },
      defaultBuilder: (context, day, focusedDay) {
        return Center(
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 14,
              fontFamily: "NotoSansKR",
              fontWeight: FontWeight.bold,
              // 사진이 있는 날만 진하게 보여준다.
              color: calendarViewModel.getEventsForDay(day).isEmpty ? Colors.grey : Colors.black,
            ),
          ),
        );
      },
    );
  }
}
