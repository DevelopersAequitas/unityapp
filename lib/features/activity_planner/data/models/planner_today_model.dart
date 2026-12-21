import '../../domain/entities/planner_today_entity.dart';
import 'planner_task_model.dart';

class PlannerTodayModel {
  final DateTime date;
  final List<PlannerTaskModel> overdue;
  final List<PlannerTaskModel> allDay;
  final List<PlannerTaskModel> timed;

  /// Null when the server did not send the key.
  final List<PlannerTaskModel>? upcoming;
  final List<PlannerTaskModel>? followUps;

  const PlannerTodayModel({
    required this.date,
    this.overdue = const [],
    this.allDay = const [],
    this.timed = const [],
    this.upcoming,
    this.followUps,
  });

  factory PlannerTodayModel.fromJson(
    Map<String, dynamic> json, {
    required DateTime fallbackDate,
  }) {
    return PlannerTodayModel(
      date: DateTime.tryParse('${json['date']}') ?? fallbackDate,
      overdue: _tasks(json['overdue']),
      allDay: _tasks(json['all_day']),
      timed: _tasks(json['timed']),
      upcoming: json['upcoming'] is List ? _tasks(json['upcoming']) : null,
      followUps: json['follow_ups'] is List ? _tasks(json['follow_ups']) : null,
    );
  }

  PlannerTodayEntity toEntity() => PlannerTodayEntity(
    date: date,
    overdue: overdue.map((t) => t.toEntity()).toList(),
    allDay: allDay.map((t) => t.toEntity()).toList(),
    timed: timed.map((t) => t.toEntity()).toList(),
    upcoming: upcoming?.map((t) => t.toEntity()).toList(),
    followUps: followUps?.map((t) => t.toEntity()).toList(),
  );

  static List<PlannerTaskModel> _tasks(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PlannerTaskModel.fromJson)
        .toList();
  }
}
