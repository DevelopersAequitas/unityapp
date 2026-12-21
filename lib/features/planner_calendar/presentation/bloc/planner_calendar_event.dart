import 'package:equatable/equatable.dart';

sealed class PlannerCalendarEvent extends Equatable {
  const PlannerCalendarEvent();

  @override
  List<Object?> get props => [];
}

class PlannerCalendarRequested extends PlannerCalendarEvent {
  final bool refresh;

  const PlannerCalendarRequested({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

/// The member chose not to connect a phone calendar for now.
class PlannerCalendarBannerDismissed extends PlannerCalendarEvent {
  const PlannerCalendarBannerDismissed();
}

/// The Calendar tab was opened. The first time, the phone calendar is offered.
class PlannerCalendarFirstOpened extends PlannerCalendarEvent {
  const PlannerCalendarFirstOpened();
}

class PlannerCalendarDaySelected extends PlannerCalendarEvent {
  final DateTime day;

  const PlannerCalendarDaySelected(this.day);

  @override
  List<Object?> get props => [day];
}

/// Moves the visible month by [delta] months (-1 or 1).
class PlannerCalendarMonthShifted extends PlannerCalendarEvent {
  final int delta;

  const PlannerCalendarMonthShifted(this.delta);

  @override
  List<Object?> get props => [delta];
}
