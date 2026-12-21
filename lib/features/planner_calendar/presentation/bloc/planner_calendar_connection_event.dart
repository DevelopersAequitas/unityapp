import 'package:equatable/equatable.dart';

sealed class PlannerCalendarConnectionEvent extends Equatable {
  const PlannerCalendarConnectionEvent();

  @override
  List<Object?> get props => [];
}

class PlannerConnectionRequested extends PlannerCalendarConnectionEvent {
  const PlannerConnectionRequested();
}

class PlannerConnectPressed extends PlannerCalendarConnectionEvent {
  const PlannerConnectPressed();
}

class PlannerCalendarToggled extends PlannerCalendarConnectionEvent {
  final String id;
  final bool selected;

  const PlannerCalendarToggled(this.id, this.selected);

  @override
  List<Object?> get props => [id, selected];
}

class PlannerDisconnectPressed extends PlannerCalendarConnectionEvent {
  const PlannerDisconnectPressed();
}

class PlannerOpenSettingsPressed extends PlannerCalendarConnectionEvent {
  const PlannerOpenSettingsPressed();
}
