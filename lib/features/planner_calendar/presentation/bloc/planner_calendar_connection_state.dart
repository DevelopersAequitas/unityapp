import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_calendar_connection_entity.dart';

enum PlannerConnectionStatus { loading, ready, failure }

class PlannerCalendarConnectionState extends Equatable {
  final PlannerConnectionStatus status;
  final PlannerCalendarConnectionEntity connection;
  final bool isBusy;

  /// True once the member changed what the calendar shows.
  final bool didChange;
  final String? errorMessage;

  const PlannerCalendarConnectionState({
    this.status = PlannerConnectionStatus.loading,
    this.connection = const PlannerCalendarConnectionEntity(),
    this.isBusy = false,
    this.didChange = false,
    this.errorMessage,
  });

  PlannerCalendarConnectionState copyWith({
    PlannerConnectionStatus? status,
    PlannerCalendarConnectionEntity? connection,
    bool? isBusy,
    bool? didChange,
    String? errorMessage,
  }) {
    return PlannerCalendarConnectionState(
      status: status ?? this.status,
      connection: connection ?? this.connection,
      isBusy: isBusy ?? this.isBusy,
      didChange: didChange ?? this.didChange,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    connection,
    isBusy,
    didChange,
    errorMessage,
  ];
}
