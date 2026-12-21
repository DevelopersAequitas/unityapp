import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import '../../../activity_planner/presentation/templates/planner_template.dart';
import '../../domain/entities/planner_milestone_entity.dart';

enum PlannerMilestoneEditorStatus { editing, saving, saved, deleted, failure }

class PlannerMilestoneEditorState extends Equatable {
  final String? milestoneId;
  final String title;
  final DateTime? targetDate;
  final PlannerLinkOption? goal;
  final PlannerPersonEntity? person;
  final List<int> reminderDays;
  final bool hasAnniversary;
  final PlannerMilestoneEditorStatus status;
  final bool showErrors;
  final String? errorMessage;

  const PlannerMilestoneEditorState({
    this.milestoneId,
    this.title = '',
    this.targetDate,
    this.goal,
    this.person,
    this.reminderDays = const [],
    this.hasAnniversary = false,
    this.status = PlannerMilestoneEditorStatus.editing,
    this.showErrors = false,
    this.errorMessage,
  });

  factory PlannerMilestoneEditorState.from(
    PlannerMilestoneEntity? m, {
    PlannerLinkOption? goal,
    PlannerTemplate? template,
  }) {
    if (m == null && template != null) {
      return PlannerMilestoneEditorState(
        title: template.title,
        targetDate: template.hasDate ? template.dateFrom(DateTime.now()) : null,
        goal: goal,
        reminderDays: template.reminders,
        hasAnniversary: template.isYearly,
      );
    }
    if (m == null) return PlannerMilestoneEditorState(goal: goal);
    return PlannerMilestoneEditorState(
      milestoneId: m.id,
      title: m.title,
      targetDate: m.targetDate,
      goal: m.goalId == null
          ? null
          : PlannerLinkOption(id: m.goalId!, label: m.goalName ?? 'Goal'),
      person: m.person,
      reminderDays: m.reminderDays,
      hasAnniversary: m.hasAnniversary,
    );
  }

  bool get isEditing => milestoneId != null;

  bool get isValid => title.trim().isNotEmpty && targetDate != null;

  PlannerMilestoneEditorState copyWith({
    String? title,
    DateTime? targetDate,
    PlannerLinkOption? Function()? goal,
    PlannerPersonEntity? Function()? person,
    List<int>? reminderDays,
    bool? hasAnniversary,
    PlannerMilestoneEditorStatus? status,
    bool? showErrors,
    String? errorMessage,
  }) {
    return PlannerMilestoneEditorState(
      milestoneId: milestoneId,
      title: title ?? this.title,
      targetDate: targetDate ?? this.targetDate,
      goal: goal != null ? goal() : this.goal,
      person: person != null ? person() : this.person,
      reminderDays: reminderDays ?? this.reminderDays,
      hasAnniversary: hasAnniversary ?? this.hasAnniversary,
      status: status ?? this.status,
      showErrors: showErrors ?? this.showErrors,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    milestoneId,
    title,
    targetDate,
    goal,
    person,
    reminderDays,
    hasAnniversary,
    status,
    showErrors,
    errorMessage,
  ];
}
