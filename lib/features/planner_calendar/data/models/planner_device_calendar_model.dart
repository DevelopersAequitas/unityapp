import '../../domain/entities/planner_device_calendar_entity.dart';

class PlannerDeviceCalendarModel {
  final String id;
  final String name;
  final String? accountName;
  final bool isGoogle;

  const PlannerDeviceCalendarModel({
    required this.id,
    required this.name,
    this.accountName,
    this.isGoogle = false,
  });

  PlannerDeviceCalendarEntity toEntity({required bool isSelected}) =>
      PlannerDeviceCalendarEntity(
        id: id,
        name: name,
        accountName: accountName,
        isGoogle: isGoogle,
        isSelected: isSelected,
      );
}
