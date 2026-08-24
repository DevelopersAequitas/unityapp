import 'package:equatable/equatable.dart';

abstract class MaintenanceEvent extends Equatable {
  const MaintenanceEvent();

  @override
  List<Object?> get props => [];
}

class CheckMaintenanceStatusEvent extends MaintenanceEvent {
  final bool isSilent;

  const CheckMaintenanceStatusEvent({this.isSilent = false});

  @override
  List<Object?> get props => [isSilent];
}

class AutoTransitionToActiveEvent extends MaintenanceEvent {
  const AutoTransitionToActiveEvent();
}
