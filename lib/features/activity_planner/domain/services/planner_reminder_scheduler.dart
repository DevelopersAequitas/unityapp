import 'package:equatable/equatable.dart';

enum PlannerReminderKind { task, note, milestone }

/// One alert: when to show it and what it says.
class PlannerReminderSlot extends Equatable {
  final DateTime at;
  final String body;

  const PlannerReminderSlot({required this.at, required this.body});

  @override
  List<Object?> get props => [at, body];
}

/// Puts planner alerts on the phone itself, so they fire on time even offline
/// or when the server sends no push.
abstract class PlannerReminderScheduler {
  /// Removes every alert of this item, then schedules [slots]. Slots already
  /// in the past must be left out by the caller.
  Future<void> replace({
    required PlannerReminderKind kind,
    required String id,
    required String title,
    required List<PlannerReminderSlot> slots,
  });

  Future<void> cancel(PlannerReminderKind kind, String id);
}
