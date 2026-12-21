import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/entities/planner_goal_presets.dart';
import 'planner_goal_seed.dart';

export 'planner_goal_seed.dart';
export 'planner_goal_editor_logic.dart';

class PlannerGoalEditorState extends Equatable {
  final String? goalId;
  final int step;
  final PlannerGoalPreset? preset;
  final String name;
  final PlannerTargetType targetType;
  final double baseline;
  final double? target;
  final DateTime periodStart;
  final DateTime periodEnd;
  final PlannerTrackingMode tracking;
  final PlannerGoalSource source;
  final int? checkInWeekday;
  final int checkInMinutes;
  final List<PlannerLinkOption> tasks;
  final List<PlannerLinkOption> notes;
  final List<PlannerLinkOption> milestones;
  final PlannerGoalSeed seed;
  final PlannerGoalEditorStatus status;
  final bool showErrors;
  final String? errorMessage;

  const PlannerGoalEditorState({
    required this.periodStart,
    required this.periodEnd,
    this.goalId,
    this.step = 0,
    this.preset,
    this.name = '',
    this.targetType = PlannerTargetType.count,
    this.baseline = 0,
    this.target,
    this.tracking = PlannerTrackingMode.manual,
    this.source = PlannerGoalSource.none,
    this.checkInWeekday,
    this.checkInMinutes = 540,
    this.tasks = const [],
    this.notes = const [],
    this.milestones = const [],
    this.seed = const PlannerGoalSeed(),
    this.status = PlannerGoalEditorStatus.editing,
    this.showErrors = false,
    this.errorMessage,
  });

  PlannerGoalEditorState copyWith({
    int? step,
    PlannerGoalPreset? preset,
    String? name,
    PlannerTargetType? targetType,
    double? baseline,
    double? Function()? target,
    DateTime? periodStart,
    DateTime? periodEnd,
    PlannerTrackingMode? tracking,
    PlannerGoalSource? source,
    int? Function()? checkInWeekday,
    int? checkInMinutes,
    List<PlannerLinkOption>? tasks,
    List<PlannerLinkOption>? notes,
    List<PlannerLinkOption>? milestones,
    PlannerGoalEditorStatus? status,
    bool? showErrors,
    String? errorMessage,
  }) {
    return PlannerGoalEditorState(
      goalId: goalId,
      step: step ?? this.step,
      preset: preset ?? this.preset,
      name: name ?? this.name,
      targetType: targetType ?? this.targetType,
      baseline: baseline ?? this.baseline,
      target: target != null ? target() : this.target,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      tracking: tracking ?? this.tracking,
      source: source ?? this.source,
      checkInWeekday: checkInWeekday != null
          ? checkInWeekday()
          : this.checkInWeekday,
      checkInMinutes: checkInMinutes ?? this.checkInMinutes,
      tasks: tasks ?? this.tasks,
      notes: notes ?? this.notes,
      milestones: milestones ?? this.milestones,
      seed: seed,
      status: status ?? this.status,
      showErrors: showErrors ?? this.showErrors,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    goalId,
    step,
    preset,
    name,
    targetType,
    baseline,
    target,
    periodStart,
    periodEnd,
    tracking,
    source,
    checkInWeekday,
    checkInMinutes,
    tasks,
    notes,
    milestones,
    seed.name,
    seed.priorityId,
    seed.parentGoalId,
    status,
    showErrors,
    errorMessage,
  ];
}
