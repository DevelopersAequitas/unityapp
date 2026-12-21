import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_check_in_entity.dart';
import '../../domain/entities/planner_goal_entity.dart';

enum PlannerGoalDetailStatus { loading, success, failure }

class PlannerGoalDetailState extends Equatable {
  final PlannerGoalDetailStatus status;
  final PlannerGoalEntity goal;
  final List<PlannerCheckInEntity> checkIns;
  final bool isBusy;
  final bool isDeleted;
  final bool didChange;

  /// A manual entry that looks like an existing Peers deal, awaiting the
  /// owner's decision.
  final PlannerCheckInEntity? matchCheckIn;
  final PlannerPossibleMatch? possibleMatch;

  /// One-shot messages. Every emission resets them.
  final String? errorMessage;
  final String? infoMessage;

  const PlannerGoalDetailState({
    required this.goal,
    this.status = PlannerGoalDetailStatus.loading,
    this.checkIns = const [],
    this.isBusy = false,
    this.isDeleted = false,
    this.didChange = false,
    this.matchCheckIn,
    this.possibleMatch,
    this.errorMessage,
    this.infoMessage,
  });

  PlannerGoalDetailState copyWith({
    PlannerGoalDetailStatus? status,
    PlannerGoalEntity? goal,
    List<PlannerCheckInEntity>? checkIns,
    bool? isBusy,
    bool? isDeleted,
    bool? didChange,
    PlannerCheckInEntity? Function()? matchCheckIn,
    PlannerPossibleMatch? Function()? possibleMatch,
    String? errorMessage,
    String? infoMessage,
  }) {
    return PlannerGoalDetailState(
      status: status ?? this.status,
      goal: goal ?? this.goal,
      checkIns: checkIns ?? this.checkIns,
      isBusy: isBusy ?? this.isBusy,
      isDeleted: isDeleted ?? this.isDeleted,
      didChange: didChange ?? this.didChange,
      matchCheckIn: matchCheckIn != null ? matchCheckIn() : this.matchCheckIn,
      possibleMatch: possibleMatch != null
          ? possibleMatch()
          : this.possibleMatch,
      errorMessage: errorMessage,
      infoMessage: infoMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    goal,
    checkIns,
    isBusy,
    isDeleted,
    didChange,
    matchCheckIn,
    possibleMatch,
    errorMessage,
    infoMessage,
  ];
}
