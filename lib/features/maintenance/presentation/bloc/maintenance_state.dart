import 'package:equatable/equatable.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';

abstract class MaintenanceState extends Equatable {
  final MaintenanceEntity entity;

  const MaintenanceState({this.entity = MaintenanceEntity.empty});

  @override
  List<Object?> get props => [entity];
}

class MaintenanceInitialState extends MaintenanceState {
  const MaintenanceInitialState() : super();
}

class MaintenanceLoadingState extends MaintenanceState {
  const MaintenanceLoadingState({super.entity});
}

class MaintenanceLoadedState extends MaintenanceState {
  const MaintenanceLoadedState({required super.entity});
}

class MaintenanceErrorState extends MaintenanceState {
  final String message;

  const MaintenanceErrorState({required this.message, super.entity});

  @override
  List<Object?> get props => [message, entity];
}
