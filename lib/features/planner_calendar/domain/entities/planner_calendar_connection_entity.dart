import 'package:equatable/equatable.dart';
import 'planner_device_calendar_entity.dart';

enum PlannerCalendarAccess { notDetermined, granted, denied, restricted }

class PlannerCalendarConnectionEntity extends Equatable {
  final PlannerCalendarAccess access;

  /// The member chose to show phone calendars in Peers Activity.
  final bool isEnabled;
  final List<PlannerDeviceCalendarEntity> calendars;

  const PlannerCalendarConnectionEntity({
    this.access = PlannerCalendarAccess.notDetermined,
    this.isEnabled = false,
    this.calendars = const [],
  });

  bool get isConnected => isEnabled && access == PlannerCalendarAccess.granted;

  @override
  List<Object?> get props => [access, isEnabled, calendars];
}
