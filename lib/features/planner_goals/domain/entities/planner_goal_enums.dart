/// Goal categories from the goal setup page.
enum PlannerGoalCategory {
  sales,
  networking,
  referrals,
  collections,
  expansion,
  custom,
}

/// The seven measures from the target types page.
enum PlannerTargetType {
  currency,
  count,
  percentage,
  reduction,
  yesNo,
  taskCompletion,
  frequency,
}

enum PlannerTrackingMode { manual, automatic, hybrid }

/// Peers records that can feed a goal automatically.
enum PlannerGoalSource {
  none,
  dealsReceived,
  referralsGiven,
  referralsReceived,
  connections,
  oneToOnes,
  tasksCompleted,
}

/// Decided by the server, so thresholds live in one place.
enum PlannerGoalStatus { onTrack, atRisk, achieved, closed }

enum PlannerGoalFilter { active, achieved, all }

/// Who may see a celebrated achievement. Private is the default.
enum PlannerAudience { self, family, friends, team }

enum PlannerReviewDecision { keep, adjust, close }
