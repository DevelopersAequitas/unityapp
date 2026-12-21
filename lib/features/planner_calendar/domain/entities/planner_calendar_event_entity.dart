import 'package:equatable/equatable.dart';

enum PlannerEventSource { peersTask, device, meeting }

/// One item on the calendar. Device events are read-only and never leave
/// the phone.
class PlannerCalendarEventEntity extends Equatable {
  final String id;
  final PlannerEventSource source;
  final String title;

  /// Local start. For all-day events only the calendar day matters.
  final DateTime start;

  /// Local end. For all-day events this is the last day, inclusive.
  final DateTime end;
  final bool isAllDay;
  final String? calendarName;
  final String? location;
  final String? meetingUrl;

  const PlannerCalendarEventEntity({
    required this.id,
    required this.source,
    required this.title,
    required this.start,
    required this.end,
    this.isAllDay = false,
    this.calendarName,
    this.location,
    this.meetingUrl,
  });

  /// Whether the event touches the given calendar day.
  bool occursOn(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    if (isAllDay) {
      final first = DateTime(start.year, start.month, start.day);
      final last = DateTime(end.year, end.month, end.day);
      return !dayStart.isBefore(first) && !dayStart.isAfter(last);
    }
    if (!end.isAfter(start)) {
      return !start.isBefore(dayStart) && start.isBefore(dayEnd);
    }
    return start.isBefore(dayEnd) && end.isAfter(dayStart);
  }

  @override
  List<Object?> get props => [
    id,
    source,
    title,
    start,
    end,
    isAllDay,
    calendarName,
    location,
    meetingUrl,
  ];
}
