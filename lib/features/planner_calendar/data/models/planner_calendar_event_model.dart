import '../../domain/entities/planner_calendar_event_entity.dart';

/// Plain event record used by both the Peers API and the phone calendar.
class PlannerCalendarEventModel {
  final String id;
  final PlannerEventSource source;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool isAllDay;
  final String? calendarName;
  final String? location;
  final String? meetingUrl;

  const PlannerCalendarEventModel({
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

  /// Peers tasks come from the backend. All-day items carry plain dates
  /// (`start_date`, `end_date` inclusive); timed items carry UTC instants.
  static PlannerCalendarEventModel? fromJson(Map<String, dynamic> json) {
    final isAllDay = json['is_all_day'] == true;
    final start = _parse(isAllDay ? json['start_date'] : json['start_at']);
    if (start == null) return null;
    final end = _parse(isAllDay ? json['end_date'] : json['end_at']) ?? start;
    return PlannerCalendarEventModel(
      id: (json['id'] ?? '').toString(),
      source: PlannerEventSource.peersTask,
      title: (json['title'] ?? '').toString(),
      start: start,
      end: end,
      isAllDay: isAllDay,
      calendarName: json['calendar_name']?.toString(),
    );
  }

  PlannerCalendarEventEntity toEntity() => PlannerCalendarEventEntity(
    id: id,
    source: source,
    title: title,
    start: start,
    end: end,
    isAllDay: isAllDay,
    calendarName: calendarName,
    location: location,
    meetingUrl: meetingUrl,
  );

  static DateTime? _parse(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }
}
