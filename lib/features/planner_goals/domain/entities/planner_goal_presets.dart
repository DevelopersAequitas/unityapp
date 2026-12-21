import 'planner_goal_enums.dart';

/// A ready-made measure shown under a category, such as "Deal value".
class PlannerGoalPreset {
  final String key;
  final String label;
  final PlannerGoalCategory category;
  final PlannerTargetType type;
  final PlannerGoalSource source;

  const PlannerGoalPreset(
    this.key,
    this.label,
    this.category,
    this.type,
    this.source,
  );

  /// Whether Peers can count this measure without manual entry.
  bool get canAutomate => source != PlannerGoalSource.none;
}

class PlannerGoalPresets {
  const PlannerGoalPresets._();

  static const List<PlannerGoalPreset> all = [
    PlannerGoalPreset(
      'deal_value',
      'Deal value',
      PlannerGoalCategory.sales,
      PlannerTargetType.currency,
      PlannerGoalSource.dealsReceived,
    ),
    PlannerGoalPreset(
      'new_customers',
      'New customers',
      PlannerGoalCategory.sales,
      PlannerTargetType.count,
      PlannerGoalSource.none,
    ),
    PlannerGoalPreset(
      'connections',
      'Connections',
      PlannerGoalCategory.networking,
      PlannerTargetType.count,
      PlannerGoalSource.connections,
    ),
    PlannerGoalPreset(
      'one_to_ones',
      'One-to-ones',
      PlannerGoalCategory.networking,
      PlannerTargetType.count,
      PlannerGoalSource.oneToOnes,
    ),
    PlannerGoalPreset(
      'referrals_given',
      'Given',
      PlannerGoalCategory.referrals,
      PlannerTargetType.count,
      PlannerGoalSource.referralsGiven,
    ),
    PlannerGoalPreset(
      'referrals_received',
      'Received',
      PlannerGoalCategory.referrals,
      PlannerTargetType.count,
      PlannerGoalSource.referralsReceived,
    ),
    PlannerGoalPreset(
      'outstanding_balance',
      'Reduce outstanding balance',
      PlannerGoalCategory.collections,
      PlannerTargetType.reduction,
      PlannerGoalSource.none,
    ),
    PlannerGoalPreset(
      'open_branch',
      'Open a branch',
      PlannerGoalCategory.expansion,
      PlannerTargetType.yesNo,
      PlannerGoalSource.none,
    ),
    PlannerGoalPreset(
      'custom',
      'Define my own measure',
      PlannerGoalCategory.custom,
      PlannerTargetType.count,
      PlannerGoalSource.none,
    ),
  ];

  static List<PlannerGoalPreset> forCategory(PlannerGoalCategory c) =>
      all.where((p) => p.category == c).toList();

  static PlannerGoalPreset? byKey(String key) {
    for (final p in all) {
      if (p.key == key) return p;
    }
    return null;
  }
}
