import 'package:equatable/equatable.dart';
import '../../domain/entities/autopay_entities.dart';

enum AutoPayStatus { initial, loading, ready, busy, error }

class AutoPayState extends Equatable {
  const AutoPayState({
    this.status = AutoPayStatus.initial,
    this.enabled = true,
    this.blocked,
    this.plans = const [],
    this.currentSubscription,
    this.manualRenewalEligibility,
    this.selectedQuote,
    this.termsChangedQuote,
    this.checkoutSession,
    this.paymentMethodUrl,
    this.payments = const [],
    this.paymentsPage = 1,
    this.paymentsLastPage = 1,
    this.isLoadingPayments = false,
    this.isVerifying = false,
    this.justUpdatedSubscription = false,
    this.errorMessage,
    this.infoMessage,
  });

  final AutoPayStatus status;
  final bool enabled;
  final AutoPayBlockedEntity? blocked;
  final List<AutoPayPlanEntity> plans;
  final AutoPaySubscriptionEntity? currentSubscription;
  final AutoPayManualRenewalEligibilityEntity? manualRenewalEligibility;
  final AutoPayPlanEntity? selectedQuote;
  final AutoPayPlanEntity? termsChangedQuote;
  final AutoPayCheckoutSessionEntity? checkoutSession;
  final String? paymentMethodUrl;
  final List<AutoPayPaymentEntity> payments;
  final int paymentsPage;
  final int paymentsLastPage;
  final bool isLoadingPayments;
  final bool isVerifying;
  final bool justUpdatedSubscription;
  final String? errorMessage;
  final String? infoMessage;

  bool get hasMorePayments => paymentsPage < paymentsLastPage;

  bool get isManualPayAllowed {
    if (!enabled) return true;
    final elig = manualRenewalEligibility;
    if (elig == null) return true;
    return elig.allowed;
  }

  AutoPayState copyWith({
    AutoPayStatus? status,
    bool? enabled,
    AutoPayBlockedEntity? blocked,
    bool clearBlocked = false,
    List<AutoPayPlanEntity>? plans,
    AutoPaySubscriptionEntity? currentSubscription,
    bool clearCurrentSubscription = false,
    AutoPayManualRenewalEligibilityEntity? manualRenewalEligibility,
    bool clearEligibility = false,
    AutoPayPlanEntity? selectedQuote,
    bool clearSelectedQuote = false,
    AutoPayPlanEntity? termsChangedQuote,
    bool clearTermsChangedQuote = false,
    AutoPayCheckoutSessionEntity? checkoutSession,
    bool clearCheckoutSession = false,
    String? paymentMethodUrl,
    bool clearPaymentMethodUrl = false,
    List<AutoPayPaymentEntity>? payments,
    int? paymentsPage,
    int? paymentsLastPage,
    bool? isLoadingPayments,
    bool? isVerifying,
    bool? justUpdatedSubscription,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? infoMessage,
    bool clearInfoMessage = false,
  }) {
    return AutoPayState(
      status: status ?? this.status,
      enabled: enabled ?? this.enabled,
      blocked: clearBlocked ? null : (blocked ?? this.blocked),
      plans: plans ?? this.plans,
      currentSubscription: clearCurrentSubscription
          ? null
          : (currentSubscription ?? this.currentSubscription),
      manualRenewalEligibility: clearEligibility
          ? null
          : (manualRenewalEligibility ?? this.manualRenewalEligibility),
      selectedQuote:
          clearSelectedQuote ? null : (selectedQuote ?? this.selectedQuote),
      termsChangedQuote: clearTermsChangedQuote
          ? null
          : (termsChangedQuote ?? this.termsChangedQuote),
      checkoutSession: clearCheckoutSession
          ? null
          : (checkoutSession ?? this.checkoutSession),
      paymentMethodUrl: clearPaymentMethodUrl
          ? null
          : (paymentMethodUrl ?? this.paymentMethodUrl),
      payments: payments ?? this.payments,
      paymentsPage: paymentsPage ?? this.paymentsPage,
      paymentsLastPage: paymentsLastPage ?? this.paymentsLastPage,
      isLoadingPayments: isLoadingPayments ?? this.isLoadingPayments,
      isVerifying: isVerifying ?? this.isVerifying,
      justUpdatedSubscription:
          justUpdatedSubscription ?? this.justUpdatedSubscription,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfoMessage ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        enabled,
        blocked,
        plans,
        currentSubscription,
        manualRenewalEligibility,
        selectedQuote,
        termsChangedQuote,
        checkoutSession,
        paymentMethodUrl,
        payments,
        paymentsPage,
        paymentsLastPage,
        isLoadingPayments,
        isVerifying,
        justUpdatedSubscription,
        errorMessage,
        infoMessage,
      ];
}
