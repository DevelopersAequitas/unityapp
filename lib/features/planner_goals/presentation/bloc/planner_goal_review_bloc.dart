import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/goal_params.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/usecases/save_goal_achievement_usecase.dart';
import '../../domain/usecases/submit_goal_review_usecase.dart';

import 'planner_goal_review_event.dart';
import 'planner_goal_review_state.dart';

export 'planner_goal_review_event.dart';
export 'planner_goal_review_state.dart';

class PlannerGoalReviewBloc extends Bloc<Object, PlannerGoalReviewState> {
  final String goalId;
  final SubmitGoalReviewUseCase submitReview;
  final SaveGoalAchievementUseCase saveAchievement;

  PlannerGoalReviewBloc({
    required this.goalId,
    required this.submitReview,
    required this.saveAchievement,
  }) : super(const PlannerGoalReviewState()) {
    on<PlannerGoalReviewEdited>((e, emit) => emit(e.apply(state)));
    on<PlannerGoalReviewSubmitted>(_onReview);
    on<PlannerGoalAchievementConfirmed>(_onAchievement);
  }

  Future<void> _onReview(
    PlannerGoalReviewSubmitted event,
    Emitter<PlannerGoalReviewState> emit,
  ) async {
    if (!state.adjustValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    await _run(
      emit,
      () => submitReview(
        goalId,
        SubmitReviewParams(
          decision: state.decision,
          helped: state.helped.trim(),
          blocked: state.blocked.trim(),
          nextAction: state.nextAction.trim(),
          newTarget: state.newTarget,
          newPeriodEnd: state.newPeriodEnd,
          reason: state.reason.trim(),
        ),
      ),
    );
  }

  Future<void> _onAchievement(
    PlannerGoalAchievementConfirmed event,
    Emitter<PlannerGoalReviewState> emit,
  ) async {
    await _run(
      emit,
      () => saveAchievement(
        goalId,
        SaveAchievementParams(
          audience: state.audience,
          share: state.share && state.audience != PlannerAudience.self,
        ),
      ),
    );
  }

  Future<void> _run(
    Emitter<PlannerGoalReviewState> emit,
    Future<PlannerGoalEntity> Function() action,
  ) async {
    if (state.status == PlannerReviewStatus.saving) return;
    emit(state.copyWith(status: PlannerReviewStatus.saving));
    try {
      final goal = await action();
      emit(state.copyWith(status: PlannerReviewStatus.saved, result: goal));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerReviewStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
