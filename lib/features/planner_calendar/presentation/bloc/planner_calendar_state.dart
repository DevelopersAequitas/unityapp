import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';

enum PlannerCalendarStatus { initial, loading, success, failure }

class PlannerCalendarState extends Equatable {
  final PlannerCalendarStatus status;

  /// First day of the visible month, local time.
  final DateTime month;
  final DateTime selectedDay;
  final List<PlannerCalendarEventEntity> events;
  final String? errorMessage;

  /// Phone calendars are on and readable.
  final bool isDeviceConnected;

  /// Hides the connect prompt for this visit. Nothing is requested from the OS.
  final bool isBannerDismissed;

  /// True during pull-to-refresh. Every emission resets it.
  final bool isRefreshing;

  /// One-shot message for a failed refresh. Every emission resets it.
  final String? actionError;

  PlannerCalendarState({
    this.status = PlannerCalendarStatus.initial,
    DateTime? month,
    DateTime? selectedDay,
    this.events = const [],
    this.errorMessage,
    this.isDeviceConnected = false,
    this.isBannerDismissed = false,
    this.isRefreshing = false,
    this.actionError,
  }) : month = month ?? _firstOfMonth(DateTime.now()),
       selectedDay = selectedDay ?? _dateOnly(DateTime.now());

  static DateTime _firstOfMonth(DateTime d) => DateTime(d.year, d.month);

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<PlannerCalendarEventEntity> eventsOn(DateTime day) =>
      events.where((e) => e.occursOn(day)).toList();

  PlannerCalendarState copyWith({
    PlannerCalendarStatus? status,
    DateTime? month,
    DateTime? selectedDay,
    List<PlannerCalendarEventEntity>? events,
    String? errorMessage,
    bool? isDeviceConnected,
    bool? isBannerDismissed,
    bool? isRefreshing,
    String? actionError,
  }) {
    return PlannerCalendarState(
      status: status ?? this.status,
      month: month ?? this.month,
      selectedDay: selectedDay ?? this.selectedDay,
      events: events ?? this.events,
      errorMessage: errorMessage,
      isDeviceConnected: isDeviceConnected ?? this.isDeviceConnected,
      isBannerDismissed: isBannerDismissed ?? this.isBannerDismissed,
      isRefreshing: isRefreshing ?? false,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    month,
    selectedDay,
    events,
    errorMessage,
    isDeviceConnected,
    isBannerDismissed,
    isRefreshing,
    actionError,
  ];
}
