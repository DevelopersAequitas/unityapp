import 'package:unity_app/features/activity_planner/domain/entities/planner_task_details.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_page_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_template.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_today_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/save_planner_task_params.dart';
import 'package:unity_app/features/activity_planner/domain/repositories/planner_repository.dart';

/// In-memory repository used only by tests. It records calls and echoes
/// back what it was given, so tests can assert on the bloc's behaviour.
class FakePlannerRepository implements PlannerRepository {
  final List<SavePlannerTaskParams> created = [];
  final List<String> deleted = [];
  final Map<String, PlannerTaskStatus> statusCalls = {};
  final List<String> snoozed = [];
  final Map<String, DateTime> rescheduled = {};
  Object? failWith;

  @override
  Future<List<PlannerTemplate>> getTemplates() async => const [];

  @override
  Future<PlannerTaskEntity> createTask(SavePlannerTaskParams params) async {
    if (failWith != null) throw failWith!;
    created.add(params);
    return PlannerTaskEntity(id: 'new', title: params.title);
  }

  @override
  Future<PlannerTaskEntity> updateTask(
    String id,
    SavePlannerTaskParams params,
  ) async {
    if (failWith != null) throw failWith!;
    return PlannerTaskEntity(id: id, title: params.title);
  }

  @override
  Future<PlannerTaskEntity> updateTaskStatus(
    String id,
    PlannerTaskStatus status,
  ) async {
    if (failWith != null) throw failWith!;
    statusCalls[id] = status;
    return PlannerTaskEntity(id: id, title: 'task $id', status: status);
  }

  @override
  Future<void> deleteTask(String id) async {
    if (failWith != null) throw failWith!;
    deleted.add(id);
  }

  @override
  Future<PlannerTaskPageEntity> getTasks({
    required PlannerTaskFilter filter,
    int page = 1,
  }) async {
    if (failWith != null) throw failWith!;
    return const PlannerTaskPageEntity(
      items: [
        PlannerTaskEntity(id: 'a', title: 'A'),
        PlannerTaskEntity(id: 'b', title: 'B'),
      ],
    );
  }

  @override
  Future<PlannerTaskEntity> snoozeTask(String id) async {
    if (failWith != null) throw failWith!;
    snoozed.add(id);
    return PlannerTaskEntity(id: id, title: 'task $id');
  }

  @override
  Future<PlannerTaskEntity> rescheduleTask(
    String id,
    DateTime dueAt, {
    required bool isAllDay,
  }) async {
    if (failWith != null) throw failWith!;
    rescheduled[id] = dueAt;
    return PlannerTaskEntity(
      id: id,
      title: 'task $id',
      dueAt: dueAt,
      isAllDay: isAllDay,
    );
  }

  @override
  Future<PlannerAttachment> uploadAttachment(String filePath) async {
    if (failWith != null) throw failWith!;
    return PlannerAttachment(url: 'https://files/$filePath', name: filePath);
  }

  @override
  Future<PlannerTodayEntity> getToday(DateTime date) async {
    if (failWith != null) throw failWith!;
    return PlannerTodayEntity(date: date);
  }
}
