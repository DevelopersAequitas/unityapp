import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_today_entity.dart';

enum PlannerTodayStatus { initial, loading, success, failure }

class PlannerTodayState extends Equatable {
  final PlannerTodayStatus status;
  final PlannerTodayEntity? today;
  final String? errorMessage;

  /// True while a pull-to-refresh is in flight. Every emission resets it.
  final bool isRefreshing;

  /// One-shot message for a failed action. Every emission resets it.
  final String? actionError;

  /// Goes up each time a task is finished, snoozed or moved, so the other
  /// lists know to reload.
  final int changes;

  const PlannerTodayState({
    this.status = PlannerTodayStatus.initial,
    this.today,
    this.errorMessage,
    this.isRefreshing = false,
    this.actionError,
    this.changes = 0,
  });

  PlannerTodayState copyWith({
    PlannerTodayStatus? status,
    PlannerTodayEntity? today,
    String? errorMessage,
    bool? isRefreshing,
    String? actionError,
    int? changes,
  }) {
    return PlannerTodayState(
      status: status ?? this.status,
      today: today ?? this.today,
      errorMessage: errorMessage,
      isRefreshing: isRefreshing ?? false,
      actionError: actionError,
      changes: changes ?? this.changes,
    );
  }

  @override
  List<Object?> get props => [
    status,
    today,
    errorMessage,
    isRefreshing,
    actionError,
    changes,
  ];
}
