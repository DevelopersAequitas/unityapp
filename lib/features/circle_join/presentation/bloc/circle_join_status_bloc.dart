import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circle_join/domain/entities/join_request_status.dart';
import 'package:unity/features/circle_join/domain/repositories/circle_join_repository.dart';
import 'package:unity/features/circle_join/data/datasources/circle_join_local_data_source.dart';

// Events
abstract class CircleJoinStatusEvent {}

class FetchStatusEvent extends CircleJoinStatusEvent {
  final String requestId;
  final bool silent;
  FetchStatusEvent(this.requestId, {this.silent = false});
}

class CreateJoinRequestEvent extends CircleJoinStatusEvent {
  final String circleId;
  final int categoryId;
  CreateJoinRequestEvent({required this.circleId, required this.categoryId});
}

// States
class CircleJoinStatusState {
  final bool isLoading;
  final bool creatingRequest;
  final bool fetchingStatus;
  final JoinRequestStatusEntity? request;
  final String? error;
  final bool isSuccess;

  CircleJoinStatusState({
    this.isLoading = false,
    this.creatingRequest = false,
    this.fetchingStatus = false,
    this.request,
    this.error,
    this.isSuccess = false,
  });

  CircleJoinStatusState copyWith({
    bool? isLoading,
    bool? creatingRequest,
    bool? fetchingStatus,
    JoinRequestStatusEntity? request,
    String? error,
    bool? isSuccess,
  }) {
    return CircleJoinStatusState(
      isLoading: isLoading ?? this.isLoading,
      creatingRequest: creatingRequest ?? this.creatingRequest,
      fetchingStatus: fetchingStatus ?? this.fetchingStatus,
      request: request ?? this.request,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

// Bloc
class CircleJoinStatusBloc extends Bloc<CircleJoinStatusEvent, CircleJoinStatusState> {
  final CircleJoinRepository _repository;
  final CircleJoinLocalDataSource _localDataSource = CircleJoinLocalDataSource();

  CircleJoinStatusBloc(this._repository) : super(CircleJoinStatusState()) {
    
    on<FetchStatusEvent>((event, emit) async {
      debugPrint('[CircleJoinStatusBloc] Fetching status for requestId: ${event.requestId} (silent: ${event.silent})');
      if (event.silent) {
        emit(state.copyWith(fetchingStatus: true, error: null));
      } else {
        emit(state.copyWith(isLoading: true, error: null));
      }

      final result = await _repository.getJoinRequestStatus(event.requestId);

      if (result.isSuccess) {
        final req = result.successData!;
        debugPrint('[CircleJoinStatusBloc] Status fetched successfully for ${event.requestId}: status=${req.status.name}');
        // Update local storage status
        await _localDataSource.updateStatus(event.requestId, req.status.name);

        if (req.status == JoinRequestStatus.approved ||
            req.status == JoinRequestStatus.rejected ||
            req.isRejected) {
          final circleId = await _localDataSource.getCircleId(event.requestId);
          if (circleId != null) {
            await _localDataSource.removeJoinRequest(circleId);
          }
          await _localDataSource.removeJoinRequest(event.requestId);
        }
        
        emit(state.copyWith(
          isLoading: false,
          fetchingStatus: false,
          request: req,
          isSuccess: req.status == JoinRequestStatus.approved,
        ));
      } else {
        final errMsg = result.errorFailure?.message ?? 'Failed to load status';
        debugPrint('[CircleJoinStatusBloc] Error fetching status for ${event.requestId}: $errMsg');
        emit(state.copyWith(
          isLoading: false,
          fetchingStatus: false,
          error: errMsg,
        ));
      }
    });

    on<CreateJoinRequestEvent>((event, emit) async {
      emit(state.copyWith(creatingRequest: true, error: null));

      final result = await _repository.createJoinRequest(
        circleId: event.circleId,
        categoryId: event.categoryId,
      );

      if (result.isSuccess) {
        final requestId = result.successData!;
        // Save to local storage
        await _localDataSource.saveJoinRequest(
          circleId: event.circleId,
          requestId: requestId,
          status: JoinRequestStatus.pending.name,
        );

        emit(state.copyWith(
          creatingRequest: false,
          isSuccess: false,
        ));
        
        // Fetch status immediately
        add(FetchStatusEvent(requestId));
      } else {
        emit(state.copyWith(
          creatingRequest: false,
          error: result.errorFailure?.message ?? 'Failed to submit join request',
        ));
      }
    });
  }
}
