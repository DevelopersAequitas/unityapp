import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/domain/usecases/get_maintenance_status_usecase.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_event.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_state.dart';

class MaintenanceBloc extends Bloc<MaintenanceEvent, MaintenanceState> {
  final GetMaintenanceStatusUseCase getMaintenanceStatusUseCase;
  Timer? _scheduledStartTimer;

  MaintenanceBloc({required this.getMaintenanceStatusUseCase})
      : super(const MaintenanceInitialState()) {
    on<CheckMaintenanceStatusEvent>(_onCheckStatus);
    on<AutoTransitionToActiveEvent>(_onAutoTransition);
  }

  Future<void> _onCheckStatus(
    CheckMaintenanceStatusEvent event,
    Emitter<MaintenanceState> emit,
  ) async {
    if (!event.isSilent) {
      emit(MaintenanceLoadingState(entity: state.entity));
    }

    try {
      final entity = await getMaintenanceStatusUseCase.execute();
      _scheduleAutoTransition(entity);
      emit(MaintenanceLoadedState(entity: entity));
    } catch (e) {
      emit(
        MaintenanceErrorState(
          message: 'Unable to check maintenance status. Please try again.',
          entity: state.entity,
        ),
      );
    }
  }

  void _onAutoTransition(
    AutoTransitionToActiveEvent event,
    Emitter<MaintenanceState> emit,
  ) {
    final current = state.entity;
    final activeEntity = MaintenanceEntity(
      status: MaintenanceStatus.active,
      title: current.title.isEmpty ? "We're under maintenance" : current.title,
      message: current.message,
      startTime: current.startTime,
      endTime: current.endTime,
      expectedDurationMinutes: current.expectedDurationMinutes,
      supportEmail: current.supportEmail,
    );
    emit(MaintenanceLoadedState(entity: activeEntity));
  }

  void _scheduleAutoTransition(MaintenanceEntity entity) {
    _scheduledStartTimer?.cancel();
    if (entity.isScheduled && entity.startTime != null) {
      final diff = entity.startTime!.difference(DateTime.now());
      if (!diff.isNegative) {
        _scheduledStartTimer = Timer(diff, () {
          add(const AutoTransitionToActiveEvent());
        });
      }
    }
  }

  @override
  Future<void> close() {
    _scheduledStartTimer?.cancel();
    return super.close();
  }
}
