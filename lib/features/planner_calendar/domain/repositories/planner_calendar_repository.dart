import '../entities/planner_calendar_connection_entity.dart';
import '../entities/planner_calendar_event_entity.dart';

abstract class PlannerCalendarRepository {
  /// Peers tasks plus events from the selected phone calendars, by start.
  Future<List<PlannerCalendarEventEntity>> getEvents(
    DateTime from,
    DateTime to,
  );

  /// Reads the current state without showing any permission prompt.
  Future<PlannerCalendarConnectionEntity> getConnection();

  /// Asks for calendar access, then turns the phone calendars on.
  Future<PlannerCalendarConnectionEntity> connect();

  /// True the first time only, and only when phone calendars are not on yet.
  /// It marks the member as asked, so the prompt never repeats.
  Future<bool> claimFirstAsk();

  Future<PlannerCalendarConnectionEntity> setCalendarSelected(
    String id,
    bool selected,
  );

  /// Stops showing phone calendars. System permission stays with the OS.
  Future<PlannerCalendarConnectionEntity> disconnect();

  Future<void> openSystemSettings();
}
