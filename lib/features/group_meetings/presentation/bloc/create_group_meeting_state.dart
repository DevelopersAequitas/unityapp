import 'package:equatable/equatable.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';

class CreateGroupMeetingState extends Equatable {
  /// Null until the admin settings are loaded.
  final GroupMeetingConfig? config;
  final String? configError;
  final GroupMeetingDraft draft;
  final GroupMeetingStep step;

  /// What to fix, shown once, when Continue is tapped too early.
  final String? problem;
  final bool isSending;
  final String? error;
  final GroupMeetingEntity? created;

  const CreateGroupMeetingState({
    this.config,
    this.configError,
    this.draft = const GroupMeetingDraft(),
    this.step = GroupMeetingStep.occasion,
    this.problem,
    this.isSending = false,
    this.error,
    this.created,
  });

  /// Everything shown once is dropped unless it is given again.
  CreateGroupMeetingState next({
    GroupMeetingConfig? config,
    String? configError,
    GroupMeetingDraft? draft,
    GroupMeetingStep? step,
    String? problem,
    bool isSending = false,
    String? error,
    GroupMeetingEntity? created,
  }) => CreateGroupMeetingState(
    config: config ?? this.config,
    configError: configError,
    draft: draft ?? this.draft,
    step: step ?? this.step,
    problem: problem,
    isSending: isSending,
    error: error,
    created: created,
  );

  @override
  List<Object?> get props => [
    config,
    configError,
    draft,
    step,
    problem,
    isSending,
    error,
    created,
  ];
}
