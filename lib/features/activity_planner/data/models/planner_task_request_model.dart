import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import 'planner_json.dart';

/// Builds the request body for creating or editing a task.
class PlannerTaskRequestModel {
  const PlannerTaskRequestModel._();

  static Map<String, dynamic> toJson(SavePlannerTaskParams p) {
    final due = p.dueAt;
    final description = p.description?.trim() ?? '';
    return {
      'title': p.title.trim(),
      'description': description.isEmpty ? null : description,
      'is_all_day': p.isAllDay,
      'due_at': (due != null && !p.isAllDay)
          ? AppDateFormatter.toUtcIsoString(due)
          : null,
      'due_date': (due != null && p.isAllDay) ? dateOnly(due) : null,
      'priority': priorityValue(p.priority),
      'status': statusValue(p.status),
      'reminder_offsets_minutes': p.reminderOffsets,
      'person_ids': p.personIds,
      'external_people': [
        for (final e in p.externalPeople)
          {'name': e.name, 'phone': e.phone, 'company': e.company},
      ],
      if (p.isFollowUp != null) 'is_follow_up': p.isFollowUp,
      ..._details(p),
      'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
    };
  }

  static Map<String, dynamic> reschedule(DateTime due, bool isAllDay) => {
    'is_all_day': isAllDay,
    'due_at': isAllDay ? null : AppDateFormatter.toUtcIsoString(due),
    'due_date': isAllDay ? dateOnly(due) : null,
    'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
  };

  static Map<String, dynamic> _details(SavePlannerTaskParams p) {
    final d = p.details;
    final repeat = d.repeat;
    final link = (d.linkUrl ?? '').trim();
    return {
      'subtasks': [
        for (final s in d.subtasks)
          {
            if (s.id.isNotEmpty) 'id': s.id,
            'title': s.title.trim(),
            'is_done': s.isDone,
          },
      ],
      'repeat': repeat == null
          ? null
          : {
              'frequency': repeat.frequency.name,
              'interval': repeat.interval,
              'weekday': repeat.weekday,
              'week_of_month': repeat.weekOfMonth,
              'ends_on': repeat.endsOn == null
                  ? null
                  : PlannerJson.formatDate(repeat.endsOn!),
            },
      // Only meaningful when a repeating task is edited.
      'apply_to': p.scope == PlannerRepeatScope.future ? 'future' : 'this',
      'tags': d.tags,
      'link_url': link.isEmpty ? null : link,
      'goal_id': d.goal?.id,
      'milestone_id': d.milestone?.id,
      'attachments': [
        for (final a in d.attachments) {'url': a.url, 'name': a.name},
      ],
    };
  }

  static String dateOnly(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-$m-$day';
  }

  static String priorityValue(PlannerTaskPriority v) => v.name;

  static String statusValue(PlannerTaskStatus v) {
    switch (v) {
      case PlannerTaskStatus.inProgress:
        return 'in_progress';
      case PlannerTaskStatus.todo:
      case PlannerTaskStatus.waiting:
      case PlannerTaskStatus.completed:
      case PlannerTaskStatus.cancelled:
        return v.name;
    }
  }
}
