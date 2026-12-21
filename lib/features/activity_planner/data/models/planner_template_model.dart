import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_template.dart';
import 'planner_json.dart';

/// One suggestion from the admin panel.
class PlannerTemplateModel {
  const PlannerTemplateModel._();

  /// Null for an item the app cannot use: an unknown kind or no title.
  static PlannerTemplate? fromJson(Map<String, dynamic> j) {
    final kind = switch (PlannerJson.str(j['kind']).toLowerCase()) {
      'task' => PlannerTemplateKind.task,
      'note' => PlannerTemplateKind.note,
      'milestone' => PlannerTemplateKind.milestone,
      'goal' => PlannerTemplateKind.goal,
      _ => null,
    };
    final title = PlannerJson.str(j['title']).trim();
    if (kind == null || title.isEmpty) return null;
    final hour = j['hour'];
    final reminders = j['reminders'];
    return PlannerTemplate(
      kind: kind,
      title: title,
      chip: PlannerJson.str(j['chip']).trim(),
      hint: PlannerJson.str(j['hint']),
      iconKey: PlannerJson.str(j['icon']),
      body: PlannerJson.str(j['body']),
      priority: switch (PlannerJson.str(j['priority']).toLowerCase()) {
        'high' => PlannerTaskPriority.high,
        'low' => PlannerTaskPriority.low,
        _ => PlannerTaskPriority.medium,
      },
      inDays: PlannerJson.integer(j['in_days']),
      hour: hour == null ? null : PlannerJson.integer(hour),
      reminders: reminders is List
          ? [for (final r in reminders) PlannerJson.integer(r)]
          : const [],
      isMeeting: j['is_meeting'] == true,
      isYearly: j['is_yearly'] == true,
      hasDate: j['has_date'] != false,
      isFollowUp: j['is_follow_up'] == true,
      measureKey: PlannerJson.strOrNull(j['measure_key']),
    );
  }
}
