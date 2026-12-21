import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_calendar_connection_entity.dart';
import '../../domain/usecases/connect_device_calendar_usecase.dart';
import '../../domain/usecases/disconnect_device_calendar_usecase.dart';
import '../../domain/usecases/get_calendar_connection_usecase.dart';
import '../../domain/usecases/open_calendar_settings_usecase.dart';
import '../../domain/usecases/set_device_calendar_selected_usecase.dart';
import 'planner_calendar_connection_event.dart';
import 'planner_calendar_connection_state.dart';

class PlannerCalendarConnectionBloc
    extends
        Bloc<PlannerCalendarConnectionEvent, PlannerCalendarConnectionState> {
  final GetCalendarConnectionUseCase getConnection;
  final ConnectDeviceCalendarUseCase connect;
  final SetDeviceCalendarSelectedUseCase setSelected;
  final DisconnectDeviceCalendarUseCase disconnect;
  final OpenCalendarSettingsUseCase openSettings;

  PlannerCalendarConnectionBloc({
    required this.getConnection,
    required this.connect,
    required this.setSelected,
    required this.disconnect,
    required this.openSettings,
  }) : super(const PlannerCalendarConnectionState()) {
    on<PlannerConnectionRequested>(
      (e, emit) => _apply(emit, getConnection.call, changes: false),
    );
    on<PlannerConnectPressed>((e, emit) => _apply(emit, connect.call));
    on<PlannerCalendarToggled>(
      (e, emit) => _apply(emit, () => setSelected(e.id, e.selected)),
    );
    on<PlannerDisconnectPressed>((e, emit) => _apply(emit, disconnect.call));
    on<PlannerOpenSettingsPressed>(_onOpenSettings);
  }

  Future<void> _apply(
    Emitter<PlannerCalendarConnectionState> emit,
    Future<PlannerCalendarConnectionEntity> Function() action, {
    bool changes = true,
  }) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true));
    try {
      final connection = await action();
      emit(
        state.copyWith(
          status: PlannerConnectionStatus.ready,
          connection: connection,
          isBusy: false,
          didChange: state.didChange || changes,
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      emit(
        state.copyWith(
          isBusy: false,
          status: state.status == PlannerConnectionStatus.loading
              ? PlannerConnectionStatus.failure
              : state.status,
          errorMessage: message,
        ),
      );
      emit(state.copyWith());
    }
  }

  Future<void> _onOpenSettings(
    PlannerOpenSettingsPressed event,
    Emitter<PlannerCalendarConnectionState> emit,
  ) async {
    try {
      await openSettings();
    } catch (e, st) {
      emit(
        state.copyWith(errorMessage: AppErrorHandler.getDisplayMessage(e, st)),
      );
      emit(state.copyWith());
    }
  }
}
