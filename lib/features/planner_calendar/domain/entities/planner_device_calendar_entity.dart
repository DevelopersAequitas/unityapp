import 'package:equatable/equatable.dart';

/// A calendar stored on the phone (Google, iCloud, Exchange or local).
class PlannerDeviceCalendarEntity extends Equatable {
  final String id;
  final String name;
  final String? accountName;
  final bool isGoogle;
  final bool isSelected;

  const PlannerDeviceCalendarEntity({
    required this.id,
    required this.name,
    this.accountName,
    this.isGoogle = false,
    this.isSelected = false,
  });

  @override
  List<Object?> get props => [id, name, accountName, isGoogle, isSelected];
}
