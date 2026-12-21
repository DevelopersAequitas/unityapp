import 'dart:async';

import '../../../activity_planner/data/models/planner_json.dart';
import '../../../activity_planner/data/services/local_planner_reminder_scheduler.dart';
import '../../../activity_planner/domain/services/planner_reminder_plans.dart';
import '../../../activity_planner/domain/services/planner_reminder_scheduler.dart';
import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../../domain/entities/milestone_params.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../../domain/entities/planner_milestone_page_entity.dart';
import '../../domain/repositories/planner_milestones_repository.dart';
import '../datasources/planner_milestones_remote_datasource.dart';
import '../models/planner_milestone_request_model.dart';

class PlannerMilestonesRepositoryImpl implements PlannerMilestonesRepository {
  final PlannerMilestonesRemoteDataSource remote;

  final PlannerReminderScheduler reminders;

  const PlannerMilestonesRepositoryImpl({
    required this.remote,
    this.reminders = const LocalPlannerReminderScheduler(),
  });

  Future<void> _sync(Iterable<PlannerMilestoneEntity> items) async {
    final now = DateTime.now();
    for (final m in items) {
      await reminders.replace(
        kind: PlannerReminderKind.milestone,
        id: m.id,
        title: m.title,
        slots: PlannerReminderPlans.forMilestone(m, now),
      );
    }
  }

  PlannerMilestoneEntity _scheduled(PlannerMilestoneEntity m) {
    unawaited(_sync([m]));
    return m;
  }

  @override
  Future<PlannerMilestonePageEntity> getMilestones({
    required PlannerMilestoneView view,
    int page = 1,
  }) async {
    final model = await remote.getMilestones(_viewKey(view), page);
    final result = model.toEntity();
    unawaited(_sync(result.items));
    return result;
  }

  @override
  Future<PlannerMilestoneEntity> createMilestone(
    SavePlannerMilestoneParams p,
  ) async => _scheduled(
    (await remote.create(PlannerMilestoneRequestModel.save(p))).toEntity(),
  );

  @override
  Future<PlannerMilestoneEntity> updateMilestone(
    String id,
    SavePlannerMilestoneParams p,
  ) async => _scheduled(
    (await remote.update(id, PlannerMilestoneRequestModel.save(p))).toEntity(),
  );

  @override
  Future<void> deleteMilestone(String id) async {
    await remote.delete(id);
    await reminders.cancel(PlannerReminderKind.milestone, id);
  }

  @override
  Future<PlannerMilestoneEntity> achieveMilestone(
    String id,
    AchieveMilestoneParams p,
  ) async => _scheduled(
    (await remote.achieve(
      id,
      PlannerMilestoneRequestModel.achieve(p),
    )).toEntity(),
  );

  @override
  Future<PlannerMilestoneEntity> rescheduleMilestone(
    String id,
    DateTime date,
  ) async => _scheduled(
    (await remote.reschedule(id, PlannerJson.formatDate(date))).toEntity(),
  );

  @override
  Future<PlannerTaskEntity> addTask(String id, String title) async =>
      (await remote.addTask(id, title.trim())).toEntity();

  @override
  Future<String> uploadEvidence(String filePath) => remote.uploadFile(filePath);

  String _viewKey(PlannerMilestoneView view) {
    switch (view) {
      case PlannerMilestoneView.keyDates:
        return 'key_dates';
      case PlannerMilestoneView.achievements:
        return 'achievements';
      case PlannerMilestoneView.anniversaries:
        return 'anniversaries';
    }
  }
}
