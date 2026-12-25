import '../../../../../core/services/activity_limits_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/circles/domain/entities/user_circle_request_entity.dart';
import 'package:unity_app/features/circles/domain/usecases/cancel_user_circle_request_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/check_circle_request_peer_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/get_my_user_circle_requests_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/get_user_circle_request_config_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/get_user_circle_request_detail_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/submit_user_circle_request_usecase.dart';
import 'package:unity_app/features/circles/domain/usecases/update_circle_request_peers_usecase.dart';
import 'build_circle_event.dart';
import 'build_circle_state.dart';

class BuildCircleBloc extends Bloc<BuildCircleEvent, BuildCircleState> {
  final GetUserCircleRequestConfigUseCase getConfigUseCase;
  final GetMyUserCircleRequestsUseCase getMyRequestsUseCase;
  final SubmitUserCircleRequestUseCase submitRequestUseCase;
  final GetUserCircleRequestDetailUseCase getDetailUseCase;
  final UpdateCircleRequestPeersUseCase updatePeersUseCase;
  final CancelUserCircleRequestUseCase cancelRequestUseCase;
  final CheckCircleRequestPeerUseCase checkPeerUseCase;

  BuildCircleBloc({
    required this.getConfigUseCase,
    required this.getMyRequestsUseCase,
    required this.submitRequestUseCase,
    required this.getDetailUseCase,
    required this.updatePeersUseCase,
    required this.cancelRequestUseCase,
    required this.checkPeerUseCase,
  }) : super(const BuildCircleState()) {
    on<BuildCircleInitialDataRequested>(_onInitialDataRequested);
    on<BuildCircleSubmitRequested>(_onSubmitRequested);
    on<BuildCircleDetailRequested>(_onDetailRequested);
    on<BuildCircleUpdatePeersRequested>(_onUpdatePeersRequested);
    on<BuildCircleCancelRequested>(_onCancelRequested);
  }

  String _formatError(dynamic error) {
    if (error is DioException) {
      final res = error.response?.data;
      if (res is Map<String, dynamic>) {
        if (res['message'] != null) return res['message'].toString();
        if (res['errors'] is Map) {
          final map = res['errors'] as Map;
          final first = map.keys.firstOrNull;
          if (first != null) {
            final val = map[first];
            if (val is List && val.isNotEmpty) return val.first.toString();
            return val.toString();
          }
        }
      }
    }
    return error.toString().replaceAll('Exception:', '').trim();
  }

  Future<void> _onInitialDataRequested(
    BuildCircleInitialDataRequested event,
    Emitter<BuildCircleState> emit,
  ) async {
    emit(state.copyWith(
      status: BuildCircleStatus.loading,
      clearError: true,
      clearSubmittedRequestId: true,
    ));
    try {
      final results = await Future.wait([
        getConfigUseCase(),
        getMyRequestsUseCase(),
      ]);
      final config = results[0] as UserCircleRequestConfigEntity;
      final myRequests = results[1] as List<UserCircleRequestEntity>;
      UserCircleRequestEntity? active;
      for (final req in myRequests) {
        if (req.isPending || req.isUnderReview) {
          active = req;
          break;
        }
      }
      emit(state.copyWith(
        status: BuildCircleStatus.success,
        config: config,
        myRequests: myRequests,
        activeRequest: active,
        clearActiveRequest: active == null,
        clearError: true,
        clearSuccess: true,
        clearSubmittedRequestId: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuildCircleStatus.error,
        errorMessage: _formatError(e),
      ));
    }
  }

  Future<void> _onSubmitRequested(
    BuildCircleSubmitRequested event,
    Emitter<BuildCircleState> emit,
  ) async {
    if (!await ActivityLimitsService.instance.allowOrUpgrade('circle_request.create')) {
      return;
    }
    emit(state.copyWith(
      status: BuildCircleStatus.submitting,
      clearError: true,
      clearSuccess: true,
      clearSubmittedRequestId: true,
    ));
    try {
      final submitted = await submitRequestUseCase(event.payload);
      emit(state.copyWith(
        status: BuildCircleStatus.success,
        activeRequest: submitted,
        detailRequest: submitted,
        submittedRequestId: submitted.id,
        myRequests: [submitted, ...state.myRequests],
        successMessage: 'Circle request submitted successfully!',
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuildCircleStatus.error,
        errorMessage: _formatError(e),
      ));
    }
  }

  Future<void> _onDetailRequested(
    BuildCircleDetailRequested event,
    Emitter<BuildCircleState> emit,
  ) async {
    final existing = state.detailRequest?.id == event.id
        ? state.detailRequest
        : (state.activeRequest?.id == event.id
            ? state.activeRequest
            : state.myRequests.where((r) => r.id == event.id).firstOrNull);

    emit(state.copyWith(
      status: BuildCircleStatus.loading,
      detailRequest: existing,
      clearError: true,
      clearSuccess: true,
      clearSubmittedRequestId: true,
    ));
    try {
      final detail = await getDetailUseCase(event.id);
      emit(state.copyWith(
        status: BuildCircleStatus.success,
        detailRequest: detail,
        activeRequest:
            state.activeRequest?.id == detail.id ? detail : state.activeRequest,
        clearError: true,
        clearSuccess: true,
        clearSubmittedRequestId: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuildCircleStatus.error,
        errorMessage: _formatError(e),
        clearSuccess: true,
      ));
    }
  }

  Future<void> _onUpdatePeersRequested(
    BuildCircleUpdatePeersRequested event,
    Emitter<BuildCircleState> emit,
  ) async {
    emit(state.copyWith(
      status: BuildCircleStatus.updatingPeers,
      clearError: true,
      clearSuccess: true,
      clearSubmittedRequestId: true,
    ));
    try {
      final updated = await updatePeersUseCase(event.id, event.peers);
      final finalModel = (updated.recommendedPeers.isEmpty && event.peers.isNotEmpty)
          ? updated.copyWith(
              recommendedPeers: event.peers,
              recommendedPeersCount: event.peers.length,
              summary: UserCircleRequestSummaryEntity(
                totalPeers: event.peers.length,
                joinedUnityCount: event.peers.where((p) => p.hasJoinedUnity).length,
                joinedCircleCount: event.peers.where((p) => p.hasJoinedCircle).length,
                notJoinedUnityCount: event.peers.where((p) => !p.hasJoinedUnity).length,
              ),
            )
          : updated;
      final updatedList = state.myRequests
          .map((r) => r.id == finalModel.id ? finalModel : r)
          .toList();
      emit(state.copyWith(
        status: BuildCircleStatus.success,
        activeRequest: finalModel,
        detailRequest: finalModel,
        myRequests: updatedList,
        successMessage: 'Recommended peers updated successfully.',
        clearError: true,
        clearSubmittedRequestId: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuildCircleStatus.error,
        errorMessage: _formatError(e),
        clearSubmittedRequestId: true,
      ));
    }
  }

  Future<void> _onCancelRequested(
    BuildCircleCancelRequested event,
    Emitter<BuildCircleState> emit,
  ) async {
    emit(state.copyWith(
      status: BuildCircleStatus.submitting,
      clearError: true,
      clearSuccess: true,
      clearSubmittedRequestId: true,
    ));
    try {
      await cancelRequestUseCase(event.id);
      final updatedList = state.myRequests.map((r) {
        return r.id == event.id ? r.copyWith(status: 'cancelled') : r;
      }).toList();
      emit(state.copyWith(
        status: BuildCircleStatus.success,
        clearActiveRequest: state.activeRequest?.id == event.id,
        detailRequest: state.detailRequest?.id == event.id
            ? state.detailRequest!.copyWith(status: 'cancelled')
            : state.detailRequest,
        myRequests: updatedList,
        successMessage: 'Circle request cancelled.',
        clearError: true,
        clearSubmittedRequestId: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuildCircleStatus.error,
        errorMessage: _formatError(e),
        clearSubmittedRequestId: true,
      ));
    }
  }
}
