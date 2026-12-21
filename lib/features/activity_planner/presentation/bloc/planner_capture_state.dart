import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../capture/planner_capture_models.dart';

enum PlannerCaptureStatus { editing, saving, done, failed }

class PlannerCaptureState extends Equatable {
  final String text;
  final PlannerCaptureResult parsed;

  /// The type of the open tab. It is used only when the text gives no clue.
  final PlannerCaptureType? preferred;

  /// The member's own choices. They win over what was read from the text.
  final PlannerCaptureType? chosenType;
  final bool whenChosen;
  final DateTime? chosenWhen;
  final bool chosenHasTime;
  final PlannerTaskPriority? chosenPriority;

  /// Reminder in minutes (tasks) or days (milestones), a pin and the meeting
  /// layout (notes), as set with the quick options.
  final int? reminderMinutes;
  final int? reminderDays;
  final bool pinned;
  final bool meeting;
  final PlannerCaptureStatus status;
  final String? error;
  final PlannerCaptureOutcome? outcome;

  const PlannerCaptureState({
    this.text = '',
    this.parsed = PlannerCaptureResult.empty,
    this.preferred,
    this.chosenType,
    this.whenChosen = false,
    this.chosenWhen,
    this.chosenHasTime = false,
    this.chosenPriority,
    this.reminderMinutes,
    this.reminderDays,
    this.pinned = false,
    this.meeting = false,
    this.status = PlannerCaptureStatus.editing,
    this.error,
    this.outcome,
  });

  PlannerCaptureType get type =>
      chosenType ?? (parsed.isSure ? parsed.type : preferred ?? parsed.type);
  DateTime? get when => whenChosen ? chosenWhen : parsed.when;
  bool get hasTime => whenChosen ? chosenHasTime : parsed.hasTime;
  PlannerTaskPriority get priority => chosenPriority ?? parsed.priority;
  String get title => parsed.title;

  /// Whether to tell the member the type is a guess.
  /// Everything the member set by hand, for the review sheet.
  PlannerCaptureOptions get options => PlannerCaptureOptions(
    when: whenChosen ? chosenWhen : null,
    hasTime: chosenHasTime,
    priority: chosenPriority,
    reminderMinutes: reminderMinutes,
    reminderDays: reminderDays,
    pinned: pinned,
    meeting: meeting,
  );

  bool get isGuess =>
      chosenType == null &&
      !parsed.isSure &&
      preferred == null &&
      title.isNotEmpty;

  bool get usesDate =>
      type == PlannerCaptureType.task ||
      type == PlannerCaptureType.reminder ||
      type == PlannerCaptureType.milestone;

  bool get usesPriority =>
      type == PlannerCaptureType.task || type == PlannerCaptureType.reminder;

  /// A reminder is only a reminder when it says when.
  bool get needsTime =>
      type == PlannerCaptureType.reminder && (when == null || !hasTime);

  bool get canSave =>
      title.isNotEmpty && !needsTime && status != PlannerCaptureStatus.saving;

  PlannerCaptureState withPreferred(PlannerCaptureType? type) =>
      PlannerCaptureState(
        text: text,
        parsed: parsed,
        preferred: type,
        chosenType: chosenType,
        whenChosen: whenChosen,
        chosenWhen: chosenWhen,
        chosenHasTime: chosenHasTime,
        chosenPriority: chosenPriority,
        reminderMinutes: reminderMinutes,
        reminderDays: reminderDays,
        pinned: pinned,
        meeting: meeting,
        status: status,
        error: error,
        outcome: outcome,
      );

  PlannerCaptureState copyWith({
    String? text,
    PlannerCaptureResult? parsed,
    PlannerCaptureType? chosenType,
    bool? whenChosen,
    DateTime? Function()? chosenWhen,
    bool? chosenHasTime,
    PlannerTaskPriority? chosenPriority,
    int? Function()? reminderMinutes,
    int? Function()? reminderDays,
    bool? pinned,
    bool? meeting,
    PlannerCaptureStatus? status,
    String? error,
    PlannerCaptureOutcome? outcome,
  }) {
    return PlannerCaptureState(
      text: text ?? this.text,
      parsed: parsed ?? this.parsed,
      preferred: preferred,
      chosenType: chosenType ?? this.chosenType,
      whenChosen: whenChosen ?? this.whenChosen,
      chosenWhen: chosenWhen != null ? chosenWhen() : this.chosenWhen,
      chosenHasTime: chosenHasTime ?? this.chosenHasTime,
      chosenPriority: chosenPriority ?? this.chosenPriority,
      reminderMinutes: reminderMinutes != null
          ? reminderMinutes()
          : this.reminderMinutes,
      reminderDays: reminderDays != null ? reminderDays() : this.reminderDays,
      pinned: pinned ?? this.pinned,
      meeting: meeting ?? this.meeting,
      status: status ?? this.status,
      error: error,
      outcome: outcome ?? this.outcome,
    );
  }

  @override
  List<Object?> get props => [
    text,
    parsed.title,
    parsed.type,
    parsed.when,
    parsed.hasTime,
    parsed.priority,
    parsed.isSure,
    preferred,
    chosenType,
    whenChosen,
    chosenWhen,
    chosenHasTime,
    chosenPriority,
    reminderMinutes,
    reminderDays,
    pinned,
    meeting,
    status,
    error,
  ];
}
