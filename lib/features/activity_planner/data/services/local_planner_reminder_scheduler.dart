import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../domain/services/planner_reminder_scheduler.dart';

/// Schedules planner alerts through the phone's own notification system.
/// A failure here never blocks saving: the alert is simply not set.
class LocalPlannerReminderScheduler implements PlannerReminderScheduler {
  const LocalPlannerReminderScheduler();

  static String _name(PlannerReminderKind kind) => kind.name;

  /// Payload `type` values match what the backend push uses, so a tap on
  /// either one opens the same screen.
  static Map<String, dynamic> payloadFor(PlannerReminderKind kind, String id) =>
      {
        'type': 'planner_${_name(kind)}_reminder',
        '${_name(kind)}_id': id,
        'planner_kind': _name(kind),
        'planner_id': id,
      };

  @override
  Future<void> replace({
    required PlannerReminderKind kind,
    required String id,
    required String title,
    required List<PlannerReminderSlot> slots,
  }) async {
    try {
      await cancel(kind, id);
      final service = LocalNotificationService.instance;
      for (var i = 0; i < slots.length; i++) {
        await service.scheduleAt(
          id: notificationIdFromKey('planner:${_name(kind)}:$id:$i'),
          at: slots[i].at,
          title: title.trim().isEmpty ? 'Peers Activity' : title.trim(),
          body: slots[i].body,
          payload: payloadFor(kind, id),
        );
      }
    } catch (e) {
      debugPrint('[PlannerReminders] could not schedule $kind $id: $e');
    }
  }

  @override
  Future<void> cancel(PlannerReminderKind kind, String id) async {
    try {
      final service = LocalNotificationService.instance;
      for (final r in await service.pendingNotifications()) {
        final raw = r.payload;
        if (raw == null || raw.isEmpty) continue;
        final data = jsonDecode(raw);
        if (data is Map &&
            data['planner_kind'] == _name(kind) &&
            data['planner_id'] == id) {
          await service.cancelById(r.id);
        }
      }
    } catch (e) {
      debugPrint('[PlannerReminders] could not cancel $kind $id: $e');
    }
  }
}
