import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_person_entity.dart';
import '../../domain/entities/planner_task_details.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import '../templates/planner_template.dart';

enum PlannerEditorStatus { editing, saving, saved, deleted, failure }

class PlannerTaskEditorState extends Equatable {
  final String? taskId;
  final String title;
  final String description;
  final DateTime? dueAt;
  final bool isAllDay;
  final PlannerTaskPriority priority;
  final PlannerTaskStatus taskStatus;
  final List<int> reminderOffsets;
  final List<PlannerPersonEntity> people;
  final PlannerTaskDetails details;
  final PlannerRepeatScope scope;
  final bool isFollowUp;
  final bool showDetails;
  final bool isUploading;
  final PlannerEditorStatus status;
  final bool showTitleError;
  final String? errorMessage;

  const PlannerTaskEditorState({
    this.taskId,
    this.title = '',
    this.description = '',
    this.dueAt,
    this.isAllDay = false,
    this.priority = PlannerTaskPriority.medium,
    this.taskStatus = PlannerTaskStatus.todo,
    this.reminderOffsets = const [],
    this.people = const [],
    this.details = const PlannerTaskDetails(),
    this.scope = PlannerRepeatScope.thisOne,
    this.isFollowUp = false,
    this.showDetails = false,
    this.isUploading = false,
    this.status = PlannerEditorStatus.editing,
    this.showTitleError = false,
    this.errorMessage,
  });

  factory PlannerTaskEditorState.fromTask(PlannerTaskEntity? task) {
    if (task == null) return const PlannerTaskEditorState();
    return PlannerTaskEditorState(
      taskId: task.id,
      title: task.title,
      description: task.description ?? '',
      dueAt: task.dueAt,
      isAllDay: task.isAllDay,
      priority: task.priority,
      taskStatus: task.status,
      reminderOffsets: task.reminderOffsets,
      people: task.people,
      details: task.details,
      isFollowUp: task.isFollowUp ?? false,
      showDetails: !task.details.isEmpty || task.people.isNotEmpty,
    );
  }

  /// An existing task, a template, or a blank task, in that order.
  factory PlannerTaskEditorState.start(
    PlannerTaskEntity? task,
    PlannerTemplate? template,
  ) => template == null || task != null
      ? PlannerTaskEditorState.fromTask(task)
      : PlannerTaskEditorState.fromTemplate(template, DateTime.now());

  /// A new task filled in from a template. Without an hour it is all day.
  factory PlannerTaskEditorState.fromTemplate(PlannerTemplate t, DateTime now) {
    return PlannerTaskEditorState(
      title: t.title,
      description: t.body,
      dueAt: t.dateFrom(now),
      isAllDay: t.hour == null,
      priority: t.priority,
      reminderOffsets: t.hour == null ? const [] : t.reminders,
      isFollowUp: t.isFollowUp,
    );
  }

  bool get isEditing => taskId != null;

  PlannerTaskEditorState copyWith({
    String? title,
    String? description,
    DateTime? Function()? dueAt,
    bool? isAllDay,
    PlannerTaskPriority? priority,
    PlannerTaskStatus? taskStatus,
    List<int>? reminderOffsets,
    List<PlannerPersonEntity>? people,
    PlannerTaskDetails? details,
    PlannerRepeatScope? scope,
    bool? isFollowUp,
    bool? showDetails,
    bool? isUploading,
    PlannerEditorStatus? status,
    bool? showTitleError,
    String? errorMessage,
  }) {
    return PlannerTaskEditorState(
      taskId: taskId,
      title: title ?? this.title,
      description: description ?? this.description,
      dueAt: dueAt != null ? dueAt() : this.dueAt,
      isAllDay: isAllDay ?? this.isAllDay,
      priority: priority ?? this.priority,
      taskStatus: taskStatus ?? this.taskStatus,
      reminderOffsets: reminderOffsets ?? this.reminderOffsets,
      people: people ?? this.people,
      details: details ?? this.details,
      scope: scope ?? this.scope,
      isFollowUp: isFollowUp ?? this.isFollowUp,
      showDetails: showDetails ?? this.showDetails,
      isUploading: isUploading ?? this.isUploading,
      status: status ?? this.status,
      showTitleError: showTitleError ?? this.showTitleError,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    taskId,
    title,
    description,
    dueAt,
    isAllDay,
    priority,
    taskStatus,
    reminderOffsets,
    people,
    details,
    scope,
    isFollowUp,
    showDetails,
    isUploading,
    status,
    showTitleError,
    errorMessage,
  ];
}
