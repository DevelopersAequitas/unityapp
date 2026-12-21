import 'package:device_calendar_plus/device_calendar_plus.dart';
import '../../domain/entities/planner_calendar_connection_entity.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';
import '../../domain/repositories/planner_calendar_repository.dart';
import '../datasources/device_calendar_datasource.dart';
import '../datasources/planner_calendar_prefs_datasource.dart';
import '../datasources/planner_calendar_remote_datasource.dart';
import '../models/planner_device_calendar_model.dart';

class PlannerCalendarRepositoryImpl implements PlannerCalendarRepository {
  final PlannerCalendarRemoteDataSource remote;
  final DeviceCalendarDataSource device;
  final PlannerCalendarPrefsDataSource prefs;

  const PlannerCalendarRepositoryImpl({
    required this.remote,
    required this.device,
    required this.prefs,
  });

  @override
  Future<List<PlannerCalendarEventEntity>> getEvents(
    DateTime from,
    DateTime to,
  ) async {
    final peers = await remote.getEvents(_date(from), _date(to));
    final events = [...peers.map((m) => m.toEntity())];
    events.addAll(await _deviceEvents(from, to));
    events.sort((a, b) => a.start.compareTo(b.start));
    return events;
  }

  /// A phone calendar problem must not hide the member's Peers tasks, so
  /// failures here simply yield no phone events. The settings screen shows
  /// the real access state.
  Future<List<PlannerCalendarEventEntity>> _deviceEvents(
    DateTime from,
    DateTime to,
  ) async {
    try {
      if (!await prefs.isEnabled()) return const [];
      if (await device.permission() != CalendarPermissionStatus.granted) {
        return const [];
      }
      final ids = await prefs.selectedIds() ?? const <String>[];
      final models = await device.listEvents(from, to, ids);
      return models.map((m) => m.toEntity()).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<PlannerCalendarConnectionEntity> getConnection() async {
    final access = _access(await device.permission());
    final enabled = await prefs.isEnabled();
    return _build(access, enabled);
  }

  @override
  Future<bool> claimFirstAsk() async {
    if (await prefs.wasAsked() || await prefs.isEnabled()) return false;
    await prefs.setAsked();
    return true;
  }

  @override
  Future<PlannerCalendarConnectionEntity> connect() async {
    final access = _access(await device.requestPermission());
    if (access != PlannerCalendarAccess.granted) return _build(access, false);
    if (await prefs.selectedIds() == null) {
      final all = await device.listCalendars();
      final google = all.where((c) => c.isGoogle).toList();
      await prefs.setSelectedIds(
        (google.isNotEmpty ? google : all).map((c) => c.id).toList(),
      );
    }
    await prefs.setEnabled(true);
    return _build(access, true);
  }

  @override
  Future<PlannerCalendarConnectionEntity> setCalendarSelected(
    String id,
    bool selected,
  ) async {
    final ids = {...(await prefs.selectedIds() ?? const <String>[])};
    selected ? ids.add(id) : ids.remove(id);
    await prefs.setSelectedIds(ids.toList());
    return getConnection();
  }

  @override
  Future<PlannerCalendarConnectionEntity> disconnect() async {
    await prefs.setEnabled(false);
    await prefs.setSelectedIds(const []);
    return getConnection();
  }

  @override
  Future<void> openSystemSettings() => device.openSettings();

  Future<PlannerCalendarConnectionEntity> _build(
    PlannerCalendarAccess access,
    bool enabled,
  ) async {
    if (!enabled || access != PlannerCalendarAccess.granted) {
      return PlannerCalendarConnectionEntity(
        access: access,
        isEnabled: enabled,
      );
    }
    final selected = {...(await prefs.selectedIds() ?? const <String>[])};
    final List<PlannerDeviceCalendarModel> calendars = await device
        .listCalendars();
    return PlannerCalendarConnectionEntity(
      access: access,
      isEnabled: true,
      calendars: [
        for (final c in calendars)
          c.toEntity(isSelected: selected.contains(c.id)),
      ],
    );
  }

  PlannerCalendarAccess _access(CalendarPermissionStatus status) {
    switch (status) {
      case CalendarPermissionStatus.granted:
        return PlannerCalendarAccess.granted;
      case CalendarPermissionStatus.restricted:
        return PlannerCalendarAccess.restricted;
      case CalendarPermissionStatus.notDetermined:
        return PlannerCalendarAccess.notDetermined;
      case CalendarPermissionStatus.denied:
      case CalendarPermissionStatus.writeOnly:
        return PlannerCalendarAccess.denied;
    }
  }

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
