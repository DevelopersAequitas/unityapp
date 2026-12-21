import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_goals/data/models/planner_goal_model.dart';
import 'package:unity_app/features/planner_goals/domain/entities/planner_goal_entity.dart';
import 'package:unity_app/features/planner_goals/domain/entities/planner_goal_enums.dart';
import 'package:unity_app/features/planner_goals/presentation/utils/planner_goal_formatters.dart';

PlannerGoalEntity goal({
  PlannerTargetType type = PlannerTargetType.currency,
  double baseline = 0,
  required double target,
  required double current,
  DateTime? start,
  DateTime? end,
}) {
  return PlannerGoalEntity(
    id: 'g1',
    name: 'Goal',
    category: PlannerGoalCategory.sales,
    measureKey: 'deal_value',
    targetType: type,
    baseline: baseline,
    target: target,
    current: current,
    periodStart: start ?? DateTime(2026, 1, 1),
    periodEnd: end ?? DateTime(2026, 3, 31),
  );
}

void main() {
  group('progress matches the design examples', () {
    test('currency 10 of 25 lakh is 40%', () {
      final g = goal(target: 2500000, current: 1000000);
      expect(PlannerGoalFormatters.percent(g.progress), '40%');
    });

    test('count 8 of 30 is 27%', () {
      final g = goal(type: PlannerTargetType.count, target: 30, current: 8);
      expect(PlannerGoalFormatters.percent(g.progress), '27%');
    });

    test('percentage 60 to 90 at 75 is 50%', () {
      final g = goal(
        type: PlannerTargetType.percentage,
        baseline: 60,
        target: 90,
        current: 75,
      );
      expect(PlannerGoalFormatters.percent(g.progress), '50%');
    });

    test('reduction counts down from the starting amount', () {
      final g = goal(
        type: PlannerTargetType.reduction,
        baseline: 100,
        target: 0,
        current: 50,
      );
      expect(g.progress, 0.5);
      expect(g.remaining, 50);
    });

    test('yes or no is done only at 1', () {
      expect(
        goal(type: PlannerTargetType.yesNo, target: 1, current: 0).progress,
        0,
      );
      expect(
        goal(type: PlannerTargetType.yesNo, target: 1, current: 1).progress,
        1,
      );
    });

    test('progress never leaves 0 to 1', () {
      expect(goal(target: 10, current: 50).progress, 1);
      expect(goal(target: 10, current: -5).progress, 0);
    });
  });

  group('pace', () {
    test('₹15 lakh in 60 days needs ₹25,000 a day', () {
      final g = goal(
        target: 1500000,
        current: 0,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 3, 1),
      );
      final now = DateTime(2025, 12, 31);
      expect(g.daysLeft(now), 60);
      expect(g.requiredPerDay(now), 25000);
    });

    test('pace gap is how far behind steady effort', () {
      final g = goal(
        type: PlannerTargetType.count,
        target: 10,
        current: 2,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 10),
      );
      // Day 5 of 10 means 5 should be done, so the gap is 3.
      expect(g.paceGap(DateTime(2026, 1, 5)), 3);
    });

    test('no pace for yes or no or frequency goals', () {
      final g = goal(type: PlannerTargetType.yesNo, target: 1, current: 0);
      expect(g.expectedProgress(DateTime(2026, 2, 1)), isNull);
      expect(g.requiredPerDay(DateTime(2026, 2, 1)), isNull);
    });
  });

  group('formatters', () {
    test('rupees use Indian grouping', () {
      expect(PlannerGoalFormatters.money(2500000), '₹25,00,000');
      expect(PlannerGoalFormatters.money(25000), '₹25,000');
      expect(PlannerGoalFormatters.money(999), '₹999');
      expect(PlannerGoalFormatters.money(1000000), '₹10,00,000');
    });
  });

  group('model', () {
    test('reads the wire names and defaults missing parts', () {
      final model = PlannerGoalModel({
        'id': 'g9',
        'name': 'Q1 business',
        'category': 'sales',
        'measure': 'deal_value',
        'target_type': 'currency',
        'baseline_value': 0,
        'target_value': '2500000',
        'current_value': 1000000,
        'period_start': '2026-01-01',
        'period_end': '2026-03-31',
        'status': 'on_track',
        'check_in': {'weekday': 1, 'minutes_after_midnight': 540},
        'history': [
          {
            'at': '2026-02-01T10:00:00Z',
            'previous_target': 2000000,
            'previous_period_end': '2026-03-01',
            'reason': 'Bigger pipeline',
          },
        ],
      });
      final g = model.toEntity();
      expect(g.target, 2500000);
      expect(g.checkInWeekday, 1);
      expect(g.checkInMinutes, 540);
      expect(g.history.single.reason, 'Bigger pipeline');
      expect(g.linkedTasks, isEmpty);
    });
  });
}
