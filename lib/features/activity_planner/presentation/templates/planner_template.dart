import 'package:flutter/widgets.dart';
import '../../domain/entities/planner_task_entity.dart';

enum PlannerTemplateKind { task, note, milestone, goal }

/// A ready-made starting point for a business professional. Picking one opens
/// the normal editor already filled in, so the member only checks and saves.
class PlannerTemplate {
  final PlannerTemplateKind kind;
  final String title;

  /// A short name for the small chips. Falls back to [title].
  final String chip;

  /// One line shown in the picker.
  final String hint;
  final IconData icon;

  /// Task description or note text.
  final String body;
  final PlannerTaskPriority priority;

  /// Days from today for a task's due date or a milestone's target date.
  final int inDays;

  /// Hour of the day for a task. Null makes it an all-day task.
  final int? hour;

  /// Task reminders in minutes, or milestone reminders in days.
  final List<int> reminders;

  /// A note laid out as meeting minutes.
  final bool isMeeting;

  /// A milestone that repeats every year.
  final bool isYearly;

  /// False when the member typed no date, so none is filled in.
  final bool hasDate;

  /// Goal measure from the existing goal presets.
  final String? measureKey;

  const PlannerTemplate({
    required this.kind,
    required this.title,
    this.chip = '',
    required this.hint,
    required this.icon,
    this.body = '',
    this.priority = PlannerTaskPriority.medium,
    this.inDays = 0,
    this.hour,
    this.reminders = const [],
    this.isMeeting = false,
    this.isYearly = false,
    this.hasDate = true,
    this.measureKey,
  });

  String get shortTitle => chip.isEmpty ? title : chip;

  /// The date this template points at, counted from [now].
  DateTime dateFrom(DateTime now) =>
      DateTime(now.year, now.month, now.day + inDays, hour ?? 0);
}
