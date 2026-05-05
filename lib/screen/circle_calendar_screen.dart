import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class CircleCalendarScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleCalendarScreen({super.key, required this.circle});

  @override
  State<CircleCalendarScreen> createState() => _CircleCalendarScreenState();
}

class _CircleCalendarScreenState extends State<CircleCalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  DateTime _currentMonth = DateTime.now();

  final List<CalendarEvent> _events = [
    CalendarEvent(
      id: '1',
      title: 'Weekly Sync',
      date: DateTime(2024, 10, 19),
      time: '10:00 AM',
      icon: 'person',
    ),
    CalendarEvent(
      id: '2',
      title: 'Project Deadline',
      date: DateTime(2024, 10, 19),
      time: '11:59 PM',
      icon: 'document',
    ),
    CalendarEvent(
      id: '3',
      title: 'Team Meeting',
      date: DateTime(2024, 10, 12),
      time: '2:00 PM',
    ),
    CalendarEvent(
      id: '4',
      title: 'Workshop',
      date: DateTime(2024, 10, 25),
      time: '3:00 PM',
    ),
    CalendarEvent(
      id: '5',
      title: 'Review Session',
      date: DateTime(2024, 10, 26),
      time: '4:00 PM',
    ),
  ];

  List<CalendarEvent> _getEventsForDate(DateTime date) {
    return _events
        .where(
          (event) =>
              event.date.year == date.year &&
              event.date.month == date.month &&
              event.date.day == date.day,
        )
        .toList();
  }

  List<DateTime> _getDatesWithEvents() {
    return _events.map((e) => e.date).toList();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isTablet = width >= 600;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);
    final double titleFontSize = scaleFor(18);
    final double eventTitleFontSize = scaleFor(16);
    final double eventTimeFontSize = scaleFor(14);

    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final daysOfWeek = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    );
    final daysInMonth = lastDayOfMonth.day;
    final startingWeekday = firstDayOfMonth.weekday % 7;

    final datesWithEvents = _getDatesWithEvents();
    final selectedDateEvents = _getEventsForDate(_selectedDate);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${widget.circle.name} Calendar',
          style: AppTypography.appBarTitle,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month/Year Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${monthNames[_currentMonth.month - 1]} ${_currentMonth.year}',
                  style: AppTypography.title.bold,
                ),
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColor.backgroundLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.chevron_left,
                          color: AppColor.iconSecondary,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(
                              _currentMonth.year,
                              _currentMonth.month - 1,
                            );
                          });
                        },
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColor.backgroundLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.chevron_right,
                          color: AppColor.iconSecondary,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(
                              _currentMonth.year,
                              _currentMonth.month + 1,
                            );
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: scaleFor(16)),

            // Calendar Grid
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.all(scaleFor(8)),
              child: Column(
                children: [
                  // Days of week header
                  Row(
                    children: daysOfWeek.map((day) {
                      return Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: AppTypography.caption.semiBold.withColor(
                              Colors.grey.shade700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: scaleFor(8)),
                  // Calendar dates
                  ...List.generate(6, (weekIndex) {
                    return Row(
                      children: List.generate(7, (dayIndex) {
                        final dateIndex =
                            weekIndex * 7 + dayIndex - startingWeekday;
                        if (dateIndex < 0 || dateIndex >= daysInMonth) {
                          return Expanded(child: Container());
                        }
                        final date = DateTime(
                          _currentMonth.year,
                          _currentMonth.month,
                          dateIndex + 1,
                        );
                        final hasEvent = datesWithEvents.any(
                          (eventDate) =>
                              eventDate.year == date.year &&
                              eventDate.month == date.month &&
                              eventDate.day == date.day,
                        );
                        final isSelected =
                            _selectedDate.year == date.year &&
                            _selectedDate.month == date.month &&
                            _selectedDate.day == date.day;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedDate = date;
                              });
                            },
                            child: Container(
                              margin: EdgeInsets.all(scaleFor(2)),
                              height: scaleFor(40),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColor.buttonbackgroundcolor
                                    : hasEvent
                                    ? AppColor.buttonbackgroundcolor
                                          .withOpacity(0.1)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(
                                        color: AppColor.buttonbackgroundcolor,
                                        width: 2,
                                      )
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  '${date.day}',
                                  style: AppTypography.body.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? Colors.white
                                        : hasEvent
                                        ? AppColor.buttonbackgroundcolor
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  }),
                ],
              ),
            ),
            SizedBox(height: scaleFor(24)),

            // Upcoming Events Section
            if (selectedDateEvents.isNotEmpty) ...[
              Text(
                'Upcoming on ${monthNames[_selectedDate.month - 1]} ${_selectedDate.day}',
                style: AppTypography.title.bold,
              ),
              SizedBox(height: scaleFor(12)),
              ...selectedDateEvents.map(
                (event) => Card(
                  margin: EdgeInsets.only(bottom: scaleFor(12)),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.all(scaleFor(12)),
                    leading: Icon(
                      event.icon == 'person'
                          ? Icons.person
                          : event.icon == 'document'
                          ? Icons.description
                          : Icons.event,
                      color: AppColor.buttonbackgroundcolor,
                      size: scaleFor(24),
                    ),
                    title: Text(event.title, style: AppTypography.titleSmall),
                    subtitle: Text(
                      event.time,
                      style: AppTypography.body.withColor(Colors.grey.shade600),
                    ),
                    trailing: Container(
                      padding: EdgeInsets.all(scaleFor(6)),
                      decoration: BoxDecoration(
                        color: AppColor.backgroundLight,
                        borderRadius: BorderRadius.circular(scaleFor(6)),
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios,
                        size: scaleFor(12),
                        color: AppColor.iconSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Add event functionality
        },
        backgroundColor: AppColor.buttonbackgroundcolor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
