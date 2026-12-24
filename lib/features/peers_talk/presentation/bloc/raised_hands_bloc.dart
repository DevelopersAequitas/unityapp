import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/decide_raised_hand_use_case.dart';
import '../../domain/usecases/set_raised_hand_use_case.dart';
import '../../domain/usecases/watch_raised_hands_use_case.dart';
import 'raised_hands_event.dart';
import 'raised_hands_state.dart';

class RaisedHandsBloc extends Bloc<RaisedHandsEvent, RaisedHandsState> {
  RaisedHandsBloc({
    required WatchRaisedHandsUseCase watchRaisedHands,
    required SetRaisedHandUseCase setRaisedHand,
    required DecideRaisedHandUseCase decideRaisedHand,
  }) : _watchRaisedHands = watchRaisedHands,
       _setRaisedHand = setRaisedHand,
       _decideRaisedHand = decideRaisedHand,
       super(const RaisedHandsState()) {
    on<RaisedHandsStarted>(_onStarted);
    on<RaisedHandSetRequested>(_onSetRequested);
    on<RaisedHandDecisionRequested>(_onDecisionRequested);
    on<RaisedHandsSnapshotReceived>(
      (event, emit) => emit(
        state.copyWith(
          status: RaisedHandsStatus.success,
          snapshot: event.snapshot,
          clearError: true,
        ),
      ),
    );
    on<RaisedHandsSnapshotFailed>(
      (event, emit) => emit(
        state.copyWith(
          status: RaisedHandsStatus.error,
          errorMessage: event.message,
        ),
      ),
    );
  }

  final WatchRaisedHandsUseCase _watchRaisedHands;
  final SetRaisedHandUseCase _setRaisedHand;
  final DecideRaisedHandUseCase _decideRaisedHand;
  StreamSubscription? _subscription;

  Future<void> _onStarted(
    RaisedHandsStarted event,
    Emitter<RaisedHandsState> emit,
  ) async {
    if (_subscription != null) return;
    emit(state.copyWith(status: RaisedHandsStatus.loading, clearError: true));
    _subscription = _watchRaisedHands().listen(
      (snapshot) => add(RaisedHandsSnapshotReceived(snapshot)),
      onError: (Object error) =>
          add(RaisedHandsSnapshotFailed(error.toString())),
    );
  }

  Future<void> _onSetRequested(
    RaisedHandSetRequested event,
    Emitter<RaisedHandsState> emit,
  ) async {
    try {
      await _setRaisedHand(event.raised);
      emit(state.copyWith(clearError: true));
    } catch (error) {
      emit(
        state.copyWith(
          status: RaisedHandsStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _onDecisionRequested(
    RaisedHandDecisionRequested event,
    Emitter<RaisedHandsState> emit,
  ) async {
    if (state.workingRequestIds.contains(event.requestId)) return;
    emit(
      state.copyWith(
        workingRequestIds: {...state.workingRequestIds, event.requestId},
      ),
    );
    try {
      await _decideRaisedHand(
        requestId: event.requestId,
        approve: event.approve,
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: RaisedHandsStatus.error,
          errorMessage: error.toString(),
        ),
      );
    } finally {
      emit(
        state.copyWith(
          workingRequestIds: {...state.workingRequestIds}
            ..remove(event.requestId),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
