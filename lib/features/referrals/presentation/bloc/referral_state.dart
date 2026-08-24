import '../../domain/entities/referral.dart';
import '../../domain/entities/referral_status_option.dart';

class ReferralState {
  final bool isLoadingGiven;
  final bool isLoadingReceived;
  final bool isSubmitting;
  final bool isUpdatingStatus;
  final bool submissionSuccess;
  final String? submissionActivityId;
  final String? successMessage;
  final String? error;
  final List<Referral> givenReferrals;
  final List<Referral> receivedReferrals;
  final int givenCount;
  final int receivedCount;
  final List<ReferralStatusOption> statusOptions;

  const ReferralState({
    this.isLoadingGiven = false,
    this.isLoadingReceived = false,
    this.isSubmitting = false,
    this.isUpdatingStatus = false,
    this.submissionSuccess = false,
    this.submissionActivityId,
    this.successMessage,
    this.error,
    this.givenReferrals = const [],
    this.receivedReferrals = const [],
    this.givenCount = 0,
    this.receivedCount = 0,
    this.statusOptions = const [],
  });

  ReferralState copyWith({
    bool? isLoadingGiven,
    bool? isLoadingReceived,
    bool? isSubmitting,
    bool? isUpdatingStatus,
    bool? submissionSuccess,
    String? submissionActivityId,
    String? successMessage,
    String? error,
    List<Referral>? givenReferrals,
    List<Referral>? receivedReferrals,
    int? givenCount,
    int? receivedCount,
    List<ReferralStatusOption>? statusOptions,
  }) {
    return ReferralState(
      isLoadingGiven: isLoadingGiven ?? this.isLoadingGiven,
      isLoadingReceived: isLoadingReceived ?? this.isLoadingReceived,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isUpdatingStatus: isUpdatingStatus ?? this.isUpdatingStatus,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      submissionActivityId: submissionActivityId,
      successMessage: successMessage,
      error: error,
      givenReferrals: givenReferrals ?? this.givenReferrals,
      receivedReferrals: receivedReferrals ?? this.receivedReferrals,
      givenCount: givenCount ?? this.givenCount,
      receivedCount: receivedCount ?? this.receivedCount,
      statusOptions: statusOptions ?? this.statusOptions,
    );
  }
}
