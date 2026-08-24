import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/auth_storage.dart';
import '../../domain/usecases/get_referrals_usecase.dart';
import '../../domain/usecases/get_referral_stats_usecase.dart';
import '../../domain/usecases/get_referral_statuses_usecase.dart';
import '../../domain/usecases/submit_referral_usecase.dart';
import '../../domain/usecases/update_referral_status_usecase.dart';
import 'referral_event.dart';
import 'referral_state.dart';

class ReferralBloc extends Bloc<ReferralEvent, ReferralState> {
  final GetReferralsUseCase getReferralsUseCase;
  final GetReferralStatsUseCase getReferralStatsUseCase;
  final GetReferralStatusesUseCase getReferralStatusesUseCase;
  final SubmitReferralUseCase submitReferralUseCase;
  final UpdateReferralStatusUseCase updateReferralStatusUseCase;

  ReferralBloc({
    required this.getReferralsUseCase,
    required this.getReferralStatsUseCase,
    required this.getReferralStatusesUseCase,
    required this.submitReferralUseCase,
    required this.updateReferralStatusUseCase,
  }) : super(const ReferralState()) {
    on<FetchReferralsEvent>(_onFetchReferrals);
    on<FetchGivenReferralsEvent>(_onFetchGivenReferrals);
    on<FetchReceivedReferralsEvent>(_onFetchReceivedReferrals);
    on<SubmitReferralFormEvent>(_onSubmitReferral);
    on<UpdateReferralStatusEvent>(_onUpdateStatus);
    on<FetchReferralStatusesEvent>(_onFetchStatuses);
    on<ResetReferralFormStateEvent>(_onResetFormState);
  }

  Future<void> _onFetchReferrals(
    FetchReferralsEvent event,
    Emitter<ReferralState> emit,
  ) async {
    add(const FetchGivenReferralsEvent());
    add(const FetchReceivedReferralsEvent());
  }

  Future<void> _onFetchGivenReferrals(
    FetchGivenReferralsEvent event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isLoadingGiven: true, error: null));
    try {
      final list = await getReferralsUseCase(filter: 'given');
      int count = list.length;
      try {
        final userId = await AuthStorage().getUserId();
        if (userId != null && userId.isNotEmpty) {
          final stats = await getReferralStatsUseCase(userId);
          count = stats.givenCount > count ? stats.givenCount : count;
        }
      } catch (_) {}

      emit(state.copyWith(
        isLoadingGiven: false,
        givenReferrals: list,
        givenCount: count,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingGiven: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onFetchReceivedReferrals(
    FetchReceivedReferralsEvent event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isLoadingReceived: true, error: null));
    try {
      final list = await getReferralsUseCase(filter: 'received');
      int count = list.length;
      try {
        final userId = await AuthStorage().getUserId();
        if (userId != null && userId.isNotEmpty) {
          final stats = await getReferralStatsUseCase(userId);
          count = stats.receivedCount > count ? stats.receivedCount : count;
        }
      } catch (_) {}

      emit(state.copyWith(
        isLoadingReceived: false,
        receivedReferrals: list,
        receivedCount: count,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingReceived: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onSubmitReferral(
    SubmitReferralFormEvent event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, error: null, submissionSuccess: false));
    try {
      final result = await submitReferralUseCase(
        toUserId: event.toUserId,
        referralType: event.referralType,
        referralDate: event.referralDate,
        referralOf: event.referralOf,
        phone: event.phone,
        email: event.email,
        address: event.address,
        hotValue: event.hotValue,
        remarks: event.remarks,
      );

      final payload = result['data'] ?? result;
      final activityId = payload['id']?.toString() ?? payload['activity_id']?.toString();
      final msg = result['message']?.toString() ?? 'Referral submitted successfully!';

      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: true,
        submissionActivityId: activityId,
        successMessage: msg,
      ));
      add(const FetchGivenReferralsEvent());
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onUpdateStatus(
    UpdateReferralStatusEvent event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isUpdatingStatus: true, error: null));
    try {
      await updateReferralStatusUseCase(
        referralId: event.referralId,
        statusId: event.statusId,
      );
      emit(state.copyWith(
        isUpdatingStatus: false,
        successMessage: 'Status updated successfully!',
      ));
      add(const FetchReceivedReferralsEvent());
    } catch (e) {
      emit(state.copyWith(
        isUpdatingStatus: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onFetchStatuses(
    FetchReferralStatusesEvent event,
    Emitter<ReferralState> emit,
  ) async {
    try {
      final statuses = await getReferralStatusesUseCase();
      emit(state.copyWith(statusOptions: statuses));
    } catch (_) {}
  }

  void _onResetFormState(
    ResetReferralFormStateEvent event,
    Emitter<ReferralState> emit,
  ) {
    emit(state.copyWith(
      isSubmitting: false,
      submissionSuccess: false,
      error: null,
      successMessage: null,
      submissionActivityId: null,
    ));
  }
}
