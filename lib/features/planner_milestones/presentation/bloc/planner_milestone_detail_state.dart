import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_milestone_entity.dart';

class PlannerMilestoneDetailState extends Equatable {
  final PlannerMilestoneEntity milestone;
  final bool isBusy;

  /// True once anything changed on the server, so the list refreshes on exit.
  final bool didChange;

  /// Close form: real date, anniversary choice and an optional proof file.
  final DateTime achieveDate;
  final bool achieveAnniversary;
  final String? evidencePath;
  final String? evidenceName;

  /// One-shot messages. Every emission resets them.
  final String? errorMessage;
  final String? infoMessage;

  const PlannerMilestoneDetailState({
    required this.milestone,
    required this.achieveDate,
    this.isBusy = false,
    this.didChange = false,
    this.achieveAnniversary = false,
    this.evidencePath,
    this.evidenceName,
    this.errorMessage,
    this.infoMessage,
  });

  PlannerMilestoneDetailState copyWith({
    PlannerMilestoneEntity? milestone,
    bool? isBusy,
    bool? didChange,
    DateTime? achieveDate,
    bool? achieveAnniversary,
    String? Function()? evidencePath,
    String? Function()? evidenceName,
    String? errorMessage,
    String? infoMessage,
  }) {
    return PlannerMilestoneDetailState(
      milestone: milestone ?? this.milestone,
      achieveDate: achieveDate ?? this.achieveDate,
      isBusy: isBusy ?? this.isBusy,
      didChange: didChange ?? this.didChange,
      achieveAnniversary: achieveAnniversary ?? this.achieveAnniversary,
      evidencePath: evidencePath != null ? evidencePath() : this.evidencePath,
      evidenceName: evidenceName != null ? evidenceName() : this.evidenceName,
      errorMessage: errorMessage,
      infoMessage: infoMessage,
    );
  }

  @override
  List<Object?> get props => [
    milestone,
    isBusy,
    didChange,
    achieveDate,
    achieveAnniversary,
    evidencePath,
    evidenceName,
    errorMessage,
    infoMessage,
  ];
}
