import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';

class SavePlannerMilestoneParams extends Equatable {
  final String title;
  final DateTime targetDate;
  final String? goalId;
  final String? personId;

  /// A contact from the phone or typed by hand. It has no Peers id.
  final PlannerPersonEntity? externalPerson;
  final List<int> reminderDays;
  final bool hasAnniversary;

  const SavePlannerMilestoneParams({
    required this.title,
    required this.targetDate,
    this.goalId,
    this.personId,
    this.externalPerson,
    this.reminderDays = const [],
    this.hasAnniversary = false,
  });

  @override
  List<Object?> get props => [
    title,
    targetDate,
    goalId,
    personId,
    externalPerson,
    reminderDays,
    hasAnniversary,
  ];
}

/// Closing a milestone: the real date is recorded and the target date kept.
class AchieveMilestoneParams extends Equatable {
  final DateTime actualDate;
  final String? evidenceUrl;
  final String? evidenceName;
  final bool hasAnniversary;

  const AchieveMilestoneParams({
    required this.actualDate,
    this.evidenceUrl,
    this.evidenceName,
    this.hasAnniversary = false,
  });

  @override
  List<Object?> get props => [
    actualDate,
    evidenceUrl,
    evidenceName,
    hasAnniversary,
  ];
}
