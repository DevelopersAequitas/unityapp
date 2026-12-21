import '../entities/planner_task_details.dart';
import '../entities/planner_task_entity.dart';
import '../entities/planner_task_page_entity.dart';
import '../entities/planner_template.dart';
import '../entities/planner_today_entity.dart';
import '../entities/save_planner_task_params.dart';

abstract class PlannerRepository {
  Future<PlannerTodayEntity> getToday(DateTime date);

  Future<PlannerTaskPageEntity> getTasks({
    required PlannerTaskFilter filter,
    int page = 1,
  });

  Future<PlannerTaskEntity> createTask(SavePlannerTaskParams params);

  Future<PlannerTaskEntity> updateTask(String id, SavePlannerTaskParams params);

  Future<PlannerTaskEntity> updateTaskStatus(
    String id,
    PlannerTaskStatus status,
  );

  Future<void> deleteTask(String id);

  /// Alerts again in 10 minutes. The due time does not change.
  Future<PlannerTaskEntity> snoozeTask(String id);

  /// Moves the due date and refreshes the alerts.
  Future<PlannerTaskEntity> rescheduleTask(
    String id,
    DateTime dueAt, {
    required bool isAllDay,
  });

  /// The suggestions to show, from the admin panel. Throws when they cannot
  /// be loaded.
  Future<List<PlannerTemplate>> getTemplates();

  /// Uploads a file and returns its stored attachment.
  Future<PlannerAttachment> uploadAttachment(String filePath);
}
