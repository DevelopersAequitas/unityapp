import 'package:device_calendar_plus/device_calendar_plus.dart';
import '../models/planner_calendar_event_model.dart';
import '../models/planner_device_calendar_model.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';

/// Reads the phone's calendars through the OS calendar database. Google
/// calendars appear here once the account is added to the phone. Nothing
/// read here is sent to the Peers servers.
abstract class DeviceCalendarDataSource {
  Future<CalendarPermissionStatus> permission();

  Future<CalendarPermissionStatus> requestPermission();

  Future<List<PlannerDeviceCalendarModel>> listCalendars();

  Future<List<PlannerCalendarEventModel>> listEvents(
    DateTime from,
    DateTime to,
    List<String> calendarIds,
  );

  Future<void> openSettings();
}

class DeviceCalendarDataSourceImpl implements DeviceCalendarDataSource {
  static const String _googleAccountType = 'com.google';
  static final RegExp _url = RegExp(r'https?://[^\s<>"]+');
  static const List<String> _meetingHosts = [
    'meet.google.com',
    'zoom.us',
    'teams.microsoft.com',
    'webex.com',
  ];

  final DeviceCalendar _plugin;

  DeviceCalendarDataSourceImpl({DeviceCalendar? plugin})
    : _plugin = plugin ?? DeviceCalendar.instance;

  @override
  Future<CalendarPermissionStatus> permission() => _plugin.hasPermissions();

  @override
  Future<CalendarPermissionStatus> requestPermission() =>
      _plugin.requestPermissions();

  @override
  Future<List<PlannerDeviceCalendarModel>> listCalendars() async {
    final calendars = await _plugin.listCalendars();
    return [
      for (final c in calendars)
        if (!c.hidden)
          PlannerDeviceCalendarModel(
            id: c.id,
            name: c.name,
            accountName: c.accountName,
            isGoogle: c.accountType == _googleAccountType,
          ),
    ];
  }

  @override
  Future<List<PlannerCalendarEventModel>> listEvents(
    DateTime from,
    DateTime to,
    List<String> calendarIds,
  ) async {
    if (calendarIds.isEmpty) return const [];
    final names = {for (final c in await listCalendars()) c.id: c.name};
    final events = await _plugin.listEvents(from, to, calendarIds: calendarIds);
    return events.map((e) => _toModel(e, names[e.calendarId])).toList();
  }

  @override
  Future<void> openSettings() => _plugin.openAppSettings();

  PlannerCalendarEventModel _toModel(Event e, String? calendarName) {
    // The plugin ends all-day events at the next midnight (half-open).
    final lastDay = e.endDate.subtract(const Duration(days: 1));
    final end = e.isAllDay
        ? (lastDay.isBefore(e.startDate) ? e.startDate : lastDay)
        : e.endDate;
    return PlannerCalendarEventModel(
      id: e.instanceId,
      source: PlannerEventSource.device,
      title: e.title.trim().isEmpty ? '(No title)' : e.title.trim(),
      start: e.startDate,
      end: end,
      isAllDay: e.isAllDay,
      calendarName: calendarName,
      location: e.location,
      meetingUrl: _meetingUrl(e),
    );
  }

  String? _meetingUrl(Event e) {
    final text = '${e.location ?? ''} ${e.description ?? ''}';
    for (final match in _url.allMatches(text)) {
      final url = match.group(0)!;
      if (_meetingHosts.any(url.contains)) return url;
    }
    return null;
  }
}
