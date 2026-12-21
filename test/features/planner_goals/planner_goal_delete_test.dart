import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_goals/domain/entities/planner_goal_entity.dart';
import 'package:unity_app/features/planner_goals/domain/entities/planner_goal_enums.dart';
import 'package:unity_app/features/planner_goals/domain/repositories/planner_goals_repository.dart';
import 'package:unity_app/features/planner_goals/domain/usecases/add_planner_check_in_usecase.dart';
import 'package:unity_app/features/planner_goals/domain/usecases/delete_planner_goal_usecase.dart';
import 'package:unity_app/features/planner_goals/domain/usecases/get_planner_check_ins_usecase.dart';
import 'package:unity_app/features/planner_goals/domain/usecases/get_planner_goal_usecase.dart';
import 'package:unity_app/features/planner_goals/domain/usecases/resolve_check_in_match_usecase.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_detail_bloc.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_detail_event.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_detail_state.dart';
import 'package:unity_app/features/planner_goals/presentation/screens/planner_goal_detail_screen.dart';

class _Repo implements PlannerGoalsRepository {
  final deleted = <String>[];

  @override
  Future<void> deleteGoal(String id) async => deleted.add(id);

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

PlannerGoalEntity _goal() => PlannerGoalEntity(
  id: 'g1',
  name: 'Grow sales',
  category: PlannerGoalCategory.sales,
  measureKey: 'deal_value',
  targetType: PlannerTargetType.currency,
  baseline: 0,
  target: 100,
  current: 10,
  periodStart: DateTime(2026, 1, 1),
  periodEnd: DateTime(2026, 3, 31),
);

void main() {
  test(
    'a deleted goal closes the screen once, not once per later state',
    () async {
      final repo = _Repo();
      final bloc = PlannerGoalDetailBloc(
        goal: _goal(),
        getGoal: GetPlannerGoalUseCase(repo),
        getCheckIns: GetPlannerCheckInsUseCase(repo),
        addCheckIn: AddPlannerCheckInUseCase(repo),
        resolveMatch: ResolveCheckInMatchUseCase(repo),
        deleteGoal: DeletePlannerGoalUseCase(repo),
      );
      final states = <PlannerGoalDetailState>[bloc.state];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const GoalDeleted());
      await bloc.stream.firstWhere((s) => s.isDeleted && !s.isBusy);
      await sub.cancel();

      expect(repo.deleted, ['g1']);
      // The deleted flag is still on in the state that follows the delete.
      expect(states.where((s) => s.isDeleted).length, greaterThan(1));
      var closes = 0;
      for (var i = 1; i < states.length; i++) {
        if (PlannerGoalDetailScreen.reactsTo(states[i - 1], states[i])) {
          closes++;
        }
      }
      expect(closes, 1);
      await bloc.close();
    },
  );

  test('errors and a new possible match still get shown', () {
    final base = PlannerGoalDetailState(goal: _goal());
    expect(
      PlannerGoalDetailScreen.reactsTo(base, base.copyWith(errorMessage: 'x')),
      isTrue,
    );
    expect(PlannerGoalDetailScreen.reactsTo(base, base), isFalse);
  });
}
