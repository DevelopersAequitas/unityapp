import '../../domain/entities/planner_link_option.dart';
import '../../domain/entities/planner_task_details.dart';
import '../../domain/entities/planner_task_entity.dart';
import 'planner_json.dart';
import 'planner_person_model.dart';

class PlannerTaskModel {
  final String id;
  final String title;
  final String? description;
  final DateTime? dueAt;
  final bool isAllDay;
  final String priority;
  final String status;
  final List<int> reminderOffsets;
  final List<PlannerPersonModel> people;
  final DateTime? completedAt;
  final Map<String, dynamic> raw;

  const PlannerTaskModel({
    required this.id,
    required this.title,
    this.description,
    this.dueAt,
    this.isAllDay = false,
    this.priority = 'medium',
    this.status = 'todo',
    this.reminderOffsets = const [],
    this.people = const [],
    this.completedAt,
    this.raw = const {},
  });

  factory PlannerTaskModel.fromJson(Map<String, dynamic> json) {
    final isAllDay = json['is_all_day'] == true;
    final rawDue = isAllDay ? json['due_date'] : json['due_at'];
    return PlannerTaskModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      dueAt: _parse(rawDue),
      isAllDay: isAllDay,
      priority: (json['priority'] ?? 'medium').toString(),
      status: (json['status'] ?? 'todo').toString(),
      reminderOffsets: _intList(json['reminder_offsets_minutes']),
      people: _people(json['people']),
      completedAt: _parse(json['completed_at']),
      raw: json,
    );
  }

  PlannerTaskEntity toEntity() => PlannerTaskEntity(
    id: id,
    title: title,
    description: description,
    dueAt: dueAt,
    isAllDay: isAllDay,
    priority: _priorityFrom(priority),
    status: statusFrom(status),
    reminderOffsets: reminderOffsets,
    people: people.map((p) => p.toEntity()).toList(),
    completedAt: completedAt,
    details: _details(raw),
    isFollowUp: _flag(raw['is_follow_up']),
  );

  static bool? _flag(dynamic v) => switch (v) {
    bool b => b,
    1 => true,
    0 => false,
    _ => null,
  };

  static PlannerTaskDetails _details(Map<String, dynamic> j) {
    final repeat = j['repeat'];
    return PlannerTaskDetails(
      subtasks: [
        for (final s in PlannerJson.maps(j['subtasks']))
          PlannerSubtask(
            id: PlannerJson.str(s['id']),
            title: PlannerJson.str(s['title']),
            isDone: s['is_done'] == true,
          ),
      ],
      repeat: repeat is Map<String, dynamic> ? _repeat(repeat) : null,
      tags: [
        for (final t in (j['tags'] is List ? j['tags'] as List : const []))
          t.toString(),
      ],
      linkUrl: PlannerJson.strOrNull(j['link_url']),
      goal: _option(j['goal'], 'name'),
      milestone: _option(j['milestone'], 'title'),
      attachments: [
        for (final a in PlannerJson.maps(j['attachments']))
          PlannerAttachment(
            url: PlannerJson.str(a['url']),
            name: PlannerJson.str(a['name']),
          ),
      ],
    );
  }

  static PlannerRepeatRule _repeat(Map<String, dynamic> r) {
    final frequency = PlannerRepeatFrequency.values.firstWhere(
      (f) => f.name == r['frequency'],
      orElse: () => PlannerRepeatFrequency.weekly,
    );
    final interval = PlannerJson.integer(r['interval']);
    return PlannerRepeatRule(
      frequency: frequency,
      interval: interval < 1 ? 1 : interval,
      endsOn: PlannerJson.date(r['ends_on']),
      weekday: r['weekday'] == null ? null : PlannerJson.integer(r['weekday']),
      weekOfMonth: r['week_of_month'] == null
          ? null
          : PlannerJson.integer(r['week_of_month']),
    );
  }

  static PlannerLinkOption? _option(dynamic raw, String nameKey) {
    if (raw is! Map<String, dynamic>) return null;
    final id = PlannerJson.str(raw['id']);
    if (id.isEmpty) return null;
    return PlannerLinkOption(
      id: id,
      label: PlannerJson.str(raw[nameKey] ?? raw['title'] ?? raw['name']),
    );
  }

  static DateTime? _parse(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  static List<int> _intList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => int.tryParse(e.toString())).whereType<int>().toList();
  }

  static List<PlannerPersonModel> _people(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PlannerPersonModel.fromJson)
        .toList();
  }

  static PlannerTaskPriority _priorityFrom(String value) {
    switch (value) {
      case 'low':
        return PlannerTaskPriority.low;
      case 'high':
        return PlannerTaskPriority.high;
      default:
        return PlannerTaskPriority.medium;
    }
  }

  static PlannerTaskStatus statusFrom(String value) {
    switch (value) {
      case 'in_progress':
        return PlannerTaskStatus.inProgress;
      case 'waiting':
        return PlannerTaskStatus.waiting;
      case 'completed':
        return PlannerTaskStatus.completed;
      case 'cancelled':
        return PlannerTaskStatus.cancelled;
      default:
        return PlannerTaskStatus.todo;
    }
  }
}
