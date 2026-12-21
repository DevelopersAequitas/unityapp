import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/usecases/add_planner_check_in_usecase.dart';
import '../../domain/usecases/delete_planner_goal_usecase.dart';
import '../../domain/usecases/get_planner_check_ins_usecase.dart';
import '../../domain/usecases/get_planner_goal_usecase.dart';
import '../../domain/usecases/resolve_check_in_match_usecase.dart';
import 'planner_goal_detail_event.dart';
import 'planner_goal_detail_state.dart';

class PlannerGoalDetailBloc
    extends Bloc<PlannerGoalDetailEvent, PlannerGoalDetailState> {
  final GetPlannerGoalUseCase getGoal;
  final GetPlannerCheckInsUseCase getCheckIns;
  final AddPlannerCheckInUseCase addCheckIn;
  final ResolveCheckInMatchUseCase resolveMatch;
  final DeletePlannerGoalUseCase deleteGoal;

  PlannerGoalDetailBloc({
    required PlannerGoalEntity goal,
    required this.getGoal,
    required this.getCheckIns,
    required this.addCheckIn,
    required this.resolveMatch,
    required this.deleteGoal,
  }) : super(PlannerGoalDetailState(goal: goal)) {
    on<GoalDetailRequested>(_onRequested);
    on<GoalDetailReplaced>(
      (e, emit) => emit(state.copyWith(goal: e.goal, didChange: true)),
    );
    on<GoalCheckInAdded>(_onCheckIn);
    on<GoalMatchResolved>(_onMatch);
    on<GoalDeleted>(_onDeleted);
  }

  Future<void> _onRequested(
    GoalDetailRequested event,
    Emitter<PlannerGoalDetailState> emit,
  ) async {
    try {
      final goal = await getGoal(state.goal.id);
      final page = await getCheckIns(goalId: goal.id);
      emit(
        state.copyWith(
          status: PlannerGoalDetailStatus.success,
          goal: goal,
          checkIns: page.items,
        ),
      );
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerGoalDetailStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  Future<void> _onCheckIn(
    GoalCheckInAdded event,
    Emitter<PlannerGoalDetailState> emit,
  ) async {
    await _guard(emit, () async {
      final result = await addCheckIn(state.goal.id, event.params);
      emit(
        state.copyWith(
          matchCheckIn: () =>
              result.possibleMatch == null ? null : result.checkIn,
          possibleMatch: () => result.possibleMatch,
          didChange: true,
        ),
      );
      await _reload(emit);
    });
  }

  Future<void> _onMatch(
    GoalMatchResolved event,
    Emitter<PlannerGoalDetailState> emit,
  ) async {
    final entry = state.matchCheckIn;
    final match = state.possibleMatch;
    if (entry == null || match == null) return;
    emit(state.copyWith(matchCheckIn: () => null, possibleMatch: () => null));
    await _guard(emit, () async {
      await resolveMatch(
        state.goal.id,
        entry.id,
        event.link ? match.dealId : null,
      );
      await _reload(emit);
    });
  }

  Future<void> _onDeleted(
    GoalDeleted event,
    Emitter<PlannerGoalDetailState> emit,
  ) async {
    await _guard(emit, () async {
      await deleteGoal(state.goal.id);
      emit(state.copyWith(isDeleted: true, didChange: true));
    });
  }

  Future<void> _reload(Emitter<PlannerGoalDetailState> emit) async {
    final goal = await getGoal(state.goal.id);
    final page = await getCheckIns(goalId: goal.id);
    emit(state.copyWith(goal: goal, checkIns: page.items, didChange: true));
  }

  Future<void> _guard(
    Emitter<PlannerGoalDetailState> emit,
    Future<void> Function() action,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true));
    try {
      await action();
      emit(state.copyWith(isBusy: false));
    } catch (e, st) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
