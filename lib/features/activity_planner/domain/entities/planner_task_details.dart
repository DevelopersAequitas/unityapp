import 'package:equatable/equatable.dart';
import 'planner_link_option.dart';

class PlannerSubtask extends Equatable {
  /// Empty for a subtask the member just typed and the server has not seen.
  final String id;
  final String title;
  final bool isDone;

  const PlannerSubtask({
    this.id = '',
    required this.title,
    this.isDone = false,
  });

  PlannerSubtask copyWith({String? title, bool? isDone}) => PlannerSubtask(
    id: id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
  );

  @override
  List<Object?> get props => [id, title, isDone];
}

enum PlannerRepeatFrequency { daily, weekly, monthly, yearly }

/// "Weekly on Friday, ends 12 Feb": a frequency, an interval and an end.
class PlannerRepeatRule extends Equatable {
  final PlannerRepeatFrequency frequency;
  final int interval;
  final DateTime? endsOn;

  /// Weekly and "nth weekday" monthly rules: 1 = Monday ... 7 = Sunday.
  /// Null means the weekday of the due date.
  final int? weekday;

  /// Monthly only. 1 to 4 for "the 2nd Friday", -1 for "the last Friday".
  /// Null means "on the same day number each month".
  final int? weekOfMonth;

  const PlannerRepeatRule({
    required this.frequency,
    this.interval = 1,
    this.endsOn,
    this.weekday,
    this.weekOfMonth,
  });

  PlannerRepeatRule copyWith({
    PlannerRepeatFrequency? frequency,
    int? interval,
    DateTime? Function()? endsOn,
    int? Function()? weekday,
    int? Function()? weekOfMonth,
  }) => PlannerRepeatRule(
    frequency: frequency ?? this.frequency,
    interval: interval ?? this.interval,
    endsOn: endsOn != null ? endsOn() : this.endsOn,
    weekday: weekday != null ? weekday() : this.weekday,
    weekOfMonth: weekOfMonth != null ? weekOfMonth() : this.weekOfMonth,
  );

  @override
  List<Object?> get props => [
    frequency,
    interval,
    endsOn,
    weekday,
    weekOfMonth,
  ];
}

class PlannerAttachment extends Equatable {
  final String url;
  final String name;

  const PlannerAttachment({required this.url, required this.name});

  @override
  List<Object?> get props => [url, name];
}

/// Everything beyond the quick-add fields, so a task can be saved with only
/// a title and grow later.
class PlannerTaskDetails extends Equatable {
  final List<PlannerSubtask> subtasks;
  final PlannerRepeatRule? repeat;
  final List<String> tags;
  final String? linkUrl;
  final PlannerLinkOption? goal;
  final PlannerLinkOption? milestone;
  final List<PlannerAttachment> attachments;

  const PlannerTaskDetails({
    this.subtasks = const [],
    this.repeat,
    this.tags = const [],
    this.linkUrl,
    this.goal,
    this.milestone,
    this.attachments = const [],
  });

  int get doneSubtasks => subtasks.where((s) => s.isDone).length;

  bool get isEmpty =>
      subtasks.isEmpty &&
      repeat == null &&
      tags.isEmpty &&
      (linkUrl ?? '').isEmpty &&
      goal == null &&
      milestone == null &&
      attachments.isEmpty;

  PlannerTaskDetails copyWith({
    List<PlannerSubtask>? subtasks,
    PlannerRepeatRule? Function()? repeat,
    List<String>? tags,
    String? Function()? linkUrl,
    PlannerLinkOption? Function()? goal,
    PlannerLinkOption? Function()? milestone,
    List<PlannerAttachment>? attachments,
  }) => PlannerTaskDetails(
    subtasks: subtasks ?? this.subtasks,
    repeat: repeat != null ? repeat() : this.repeat,
    tags: tags ?? this.tags,
    linkUrl: linkUrl != null ? linkUrl() : this.linkUrl,
    goal: goal != null ? goal() : this.goal,
    milestone: milestone != null ? milestone() : this.milestone,
    attachments: attachments ?? this.attachments,
  );

  @override
  List<Object?> get props => [
    subtasks,
    repeat,
    tags,
    linkUrl,
    goal,
    milestone,
    attachments,
  ];
}
