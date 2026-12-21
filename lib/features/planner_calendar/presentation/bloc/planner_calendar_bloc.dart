import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';
import '../../domain/usecases/connect_calendar_on_first_open_usecase.dart';
import '../../domain/usecases/get_calendar_connection_usecase.dart';
import '../../domain/usecases/get_planner_calendar_events_usecase.dart';
import 'planner_calendar_event.dart';
import 'planner_calendar_state.dart';

class PlannerCalendarBloc
    extends Bloc<PlannerCalendarEvent, PlannerCalendarState> {
  final GetPlannerCalendarEventsUseCase getEvents;
  final GetCalendarConnectionUseCase getConnection;
  final ConnectCalendarOnFirstOpenUseCase? connectOnFirstOpen;

  /// Extra events from outside the calendar, such as booked meetings.
  final Future<List<PlannerCalendarEventEntity>> Function(
    DateTime from,
    DateTime to,
  )?
  getMeetings;

  PlannerCalendarBloc({
    required this.getEvents,
    required this.getConnection,
    this.connectOnFirstOpen,
    this.getMeetings,
  }) : super(PlannerCalendarState()) {
    on<PlannerCalendarRequested>(_onRequested);
    on<PlannerCalendarBannerDismissed>(
      (e, emit) => emit(state.copyWith(isBannerDismissed: true)),
    );
    on<PlannerCalendarFirstOpened>(_onFirstOpened);
    on<PlannerCalendarDaySelected>(
      (e, emit) => emit(state.copyWith(selectedDay: e.day)),
    );
    on<PlannerCalendarMonthShifted>(_onMonthShifted);
  }

  /// Offers the phone calendar once. If the member says yes, the events load.
  Future<void> _onFirstOpened(
    PlannerCalendarFirstOpened event,
    Emitter<PlannerCalendarState> emit,
  ) async {
    try {
      final asked = await connectOnFirstOpen?.call() ?? false;
      if (asked) await _load(emit, keepList: true);
    } catch (_) {
      // The Calendar still works without the phone's events.
    }
  }

  Future<void> _onMonthShifted(
    PlannerCalendarMonthShifted event,
    Emitter<PlannerCalendarState> emit,
  ) async {
    final month = DateTime(state.month.year, state.month.month + event.delta);
    emit(state.copyWith(month: month, selectedDay: month));
    await _load(emit, keepList: false);
  }

  Future<void> _onRequested(
    PlannerCalendarRequested event,
    Emitter<PlannerCalendarState> emit,
  ) async {
    final keepList =
        event.refresh && state.status == PlannerCalendarStatus.success;
    await _load(emit, keepList: keepList);
  }

  Future<List<PlannerCalendarEventEntity>> _meetings(
    DateTime from,
    DateTime to,
  ) async {
    try {
      return await getMeetings?.call(from, to) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<bool> _isConnected() async {
    try {
      return (await getConnection()).isConnected;
    } catch (_) {
      return false;
    }
  }

  Future<void> _load(
    Emitter<PlannerCalendarState> emit, {
    required bool keepList,
  }) async {
    emit(
      keepList
          ? state.copyWith(isRefreshing: true)
          : state.copyWith(status: PlannerCalendarStatus.loading),
    );
    final month = state.month;
    try {
      final end = DateTime(month.year, month.month + 1);
      final events = [
        ...await getEvents(month, end),
        ...await _meetings(month, end),
      ]..sort((a, b) => a.start.compareTo(b.start));
      if (month != state.month) return;
      final connected = await _isConnected();
      emit(
        state.copyWith(
          status: PlannerCalendarStatus.success,
          events: events,
          isDeviceConnected: connected,
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      if (keepList) {
        emit(state.copyWith(actionError: message));
        emit(state.copyWith());
      } else {
        emit(
          state.copyWith(
            status: PlannerCalendarStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }
}
