import 'planner_goal_review_state.dart';

class PlannerGoalReviewEdited {
  final PlannerGoalReviewState Function(PlannerGoalReviewState) apply;

  const PlannerGoalReviewEdited(this.apply);
}

class PlannerGoalReviewSubmitted {
  const PlannerGoalReviewSubmitted();
}

class PlannerGoalAchievementConfirmed {
  const PlannerGoalAchievementConfirmed();
}

/// Drives both the review (keep, adjust, close) and the achievement
/// confirmation. Reflections stay private to the member.
