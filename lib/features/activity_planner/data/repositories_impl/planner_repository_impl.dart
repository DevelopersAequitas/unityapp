import 'dart:async';

import '../../domain/entities/planner_task_details.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import '../../domain/entities/planner_template.dart';
import '../../domain/entities/planner_today_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import '../../domain/repositories/planner_repository.dart';
import '../../domain/services/planner_reminder_plans.dart';
import '../../domain/services/planner_reminder_scheduler.dart';
import '../services/local_planner_reminder_scheduler.dart';
import '../datasources/planner_remote_datasource.dart';
import '../models/planner_task_request_model.dart';

class PlannerRepositoryImpl implements PlannerRepository {
  final PlannerRemoteDataSource remoteDataSource;

  final PlannerReminderScheduler reminders;

  const PlannerRepositoryImpl({
    required this.remoteDataSource,
    this.reminders = const LocalPlannerReminderScheduler(),
  });

  /// Keeps the phone's alerts equal to what the server holds for these tasks.
  Future<void> _sync(Iterable<PlannerTaskEntity> tasks) async {
    final now = DateTime.now();
    for (final t in tasks) {
      await reminders.replace(
        kind: PlannerReminderKind.task,
        id: t.id,
        title: t.title,
        slots: PlannerReminderPlans.forTask(t, now),
      );
    }
  }

  PlannerTaskEntity _scheduled(PlannerTaskEntity task) {
    unawaited(_sync([task]));
    return task;
  }

  @override
  Future<PlannerTodayEntity> getToday(DateTime date) async {
    final model = await remoteDataSource.getToday(
      PlannerTaskRequestModel.dateOnly(date),
      date,
    );
    final today = model.toEntity();
    unawaited(_sync([...today.overdue, ...today.allDay, ...today.timed]));
    return today;
  }

  @override
  Future<PlannerTaskPageEntity> getTasks({
    required PlannerTaskFilter filter,
    int page = 1,
  }) async {
    final model = await remoteDataSource.getTasks(
      filter: filter.name,
      page: page,
    );
    final result = model.toEntity();
    unawaited(_sync(result.items));
    return result;
  }

  @override
  Future<PlannerTaskEntity> createTask(SavePlannerTaskParams params) async {
    final model = await remoteDataSource.createTask(
      PlannerTaskRequestModel.toJson(params),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<PlannerTaskEntity> updateTask(
    String id,
    SavePlannerTaskParams params,
  ) async {
    final model = await remoteDataSource.updateTask(
      id,
      PlannerTaskRequestModel.toJson(params),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<PlannerTaskEntity> updateTaskStatus(
    String id,
    PlannerTaskStatus status,
  ) async {
    final model = await remoteDataSource.updateTaskStatus(
      id,
      PlannerTaskRequestModel.statusValue(status),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<void> deleteTask(String id) async {
    await remoteDataSource.deleteTask(id);
    await reminders.cancel(PlannerReminderKind.task, id);
  }

  @override
  Future<PlannerTaskEntity> snoozeTask(String id) async =>
      _scheduled((await remoteDataSource.snoozeTask(id)).toEntity());

  @override
  Future<PlannerTaskEntity> rescheduleTask(
    String id,
    DateTime dueAt, {
    required bool isAllDay,
  }) async {
    final model = await remoteDataSource.rescheduleTask(
      id,
      PlannerTaskRequestModel.reschedule(dueAt, isAllDay),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<List<PlannerTemplate>> getTemplates() =>
      remoteDataSource.getTemplates();

  @override
  Future<PlannerAttachment> uploadAttachment(String filePath) async {
    final url = await remoteDataSource.uploadFile(filePath);
    final name = filePath.split(RegExp(r'[/\\]')).last;
    return PlannerAttachment(url: url, name: name);
  }
}
