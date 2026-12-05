import 'package:equatable/equatable.dart';

/// Structured error returned by the AutoPay backend APIs.
class AutoPayException implements Exception {
  const AutoPayException({
    required this.statusCode,
    required this.message,
    this.errorCode,
    this.errors,
    this.data,
  });

  final int statusCode;
  final String? errorCode;
  final String message;
  final Object? errors;
  final Map<String, dynamic>? data;

  bool get hideAutoPay => const [
        'autopay_not_installed',
        'autopay_disabled',
        'gateway_not_configured',
      ].contains(errorCode);

  bool get isTermsChanged => errorCode == 'terms_changed';
  bool get isAlreadySubscribed => errorCode == 'already_subscribed';
  bool get isBusy => errorCode == 'busy';
  bool get isCheckoutIncomplete => errorCode == 'checkout_incomplete';
  bool get isUnauthenticated => statusCode == 401;
  bool get isRateLimited => statusCode == 429;

  Map<String, dynamic>? get quoteMap =>
      (data?['quote'] as Map?)?.cast<String, dynamic>();

  String? get existingSubscriptionId => data?['subscription_id']?.toString();

  @override
  String toString() =>
      'AutoPayException(statusCode: $statusCode, errorCode: $errorCode, message: $message)';
}

class AutoPayOfferEntity extends Equatable {
  const AutoPayOfferEntity({
    required this.type,
    required this.startReason,
    this.durationDays,
    this.upfrontAmountPaise,
    this.endsAt,
  });

  final String type; // none, free_trial, promotional_upfront
  final String startReason; // immediate, trial, promo, paid_time
  final int? durationDays;
  final int? upfrontAmountPaise;
  final String? endsAt;

  bool get isTrial => startReason == 'trial' || type == 'free_trial';
  bool get isPromo => startReason == 'promo' || type == 'promotional_upfront';
  bool get isPaidTime => startReason == 'paid_time';

  @override
  List<Object?> get props => [
        type,
        startReason,
        durationDays,
        upfrontAmountPaise,
        endsAt,
      ];
}

class AutoPayPlanEntity extends Equatable {
  const AutoPayPlanEntity({
    required this.membershipPlanId,
    required this.planName,
    required this.currency,
    required this.recurringAmountPaise,
    required this.recurringAmountText,
    required this.gstPercent,
    required this.frequencyText,
    required this.period,
    required this.billingInterval,
    required this.planMonths,
    required this.offer,
    this.todayAmountPaise,
    this.todayNote,
    this.firstFullChargeAt,
    required this.gracePeriodDays,
    required this.allowedMethods,
    required this.termsVersion,
    this.termsText,
    required this.consentText,
    required this.quoteHash,
  });

  final String membershipPlanId;
  final String planName;
  final String currency;
  final int recurringAmountPaise;
  final String recurringAmountText;
  final num gstPercent;
  final String frequencyText;
  final String period;
  final int billingInterval;
  final int planMonths;
  final AutoPayOfferEntity offer;
  final int? todayAmountPaise;
  final String? todayNote;
  final String? firstFullChargeAt;
  final int gracePeriodDays;
  final List<String> allowedMethods;
  final String termsVersion;
  final String? termsText;
  final String consentText;
  final String quoteHash;

  @override
  List<Object?> get props => [
        membershipPlanId,
        planName,
        currency,
        recurringAmountPaise,
        recurringAmountText,
        gstPercent,
        frequencyText,
        period,
        billingInterval,
        planMonths,
        offer,
        todayAmountPaise,
        todayNote,
        firstFullChargeAt,
        gracePeriodDays,
        allowedMethods,
        termsVersion,
        termsText,
        consentText,
        quoteHash,
      ];
}

class AutoPayBlockedEntity extends Equatable {
  const AutoPayBlockedEntity({
    required this.code,
    required this.message,
  });

  final String code; // region_not_supported, circle_fee_pending
  final String message;

  @override
  List<Object?> get props => [code, message];
}

class AutoPayPlansResponseEntity extends Equatable {
  const AutoPayPlansResponseEntity({
    required this.enabled,
    this.blocked,
    required this.plans,
  });

  final bool enabled;
  final AutoPayBlockedEntity? blocked;
  final List<AutoPayPlanEntity> plans;

  @override
  List<Object?> get props => [enabled, blocked, plans];
}

class AutoPayCheckoutSessionEntity extends Equatable {
  const AutoPayCheckoutSessionEntity({
    required this.subscriptionId,
    required this.status,
    required this.razorpayKeyId,
    required this.razorpaySubscriptionId,
    required this.planName,
    this.todayAmountPaise,
    this.todayNote,
    required this.recurringAmountPaise,
    required this.recurringAmountText,
    required this.currency,
    required this.frequencyText,
    required this.startReason,
    required this.offerType,
    this.offerEndsAt,
    this.firstFullChargeAt,
    required this.allowedMethods,
    required this.termsVersion,
    required this.consentText,
    this.expiresAt,
    this.prefillName,
    this.prefillEmail,
    this.prefillContact,
  });

  final String subscriptionId;
  final String status;
  final String razorpayKeyId;
  final String razorpaySubscriptionId;
  final String planName;
  final int? todayAmountPaise;
  final String? todayNote;
  final int recurringAmountPaise;
  final String recurringAmountText;
  final String currency;
  final String frequencyText;
  final String startReason;
  final String offerType;
  final String? offerEndsAt;
  final String? firstFullChargeAt;
  final List<String> allowedMethods;
  final String termsVersion;
  final String consentText;
  final String? expiresAt;
  final String? prefillName;
  final String? prefillEmail;
  final String? prefillContact;

  @override
  List<Object?> get props => [
        subscriptionId,
        status,
        razorpayKeyId,
        razorpaySubscriptionId,
        planName,
        todayAmountPaise,
        todayNote,
        recurringAmountPaise,
        recurringAmountText,
        currency,
        frequencyText,
        startReason,
        offerType,
        offerEndsAt,
        firstFullChargeAt,
        allowedMethods,
        termsVersion,
        consentText,
        expiresAt,
        prefillName,
        prefillEmail,
        prefillContact,
      ];
}

class AutoPaySubscriptionEntity extends Equatable {
  const AutoPaySubscriptionEntity({
    required this.id,
    required this.membershipPlanId,
    required this.planName,
    required this.razorpaySubscriptionId,
    required this.status,
    required this.displayStatus,
    required this.isFinal,
    required this.startReason,
    required this.offerType,
    this.upfrontAmountPaise,
    required this.recurringAmountPaise,
    required this.recurringAmountText,
    required this.currency,
    required this.frequencyText,
    this.offerEndsAt,
    this.firstFullChargeAt,
    this.nextChargeAt,
    this.nextChargeAmountPaise,
    this.paidThrough,
    this.accessEndsAt,
    this.graceEndsAt,
    this.paymentMethod,
    required this.cancelAtCycleEnd,
    this.cancelledAt,
    required this.canCancel,
    required this.canUpdatePaymentMethod,
    this.createdAt,
  });

  final String id;
  final String membershipPlanId;
  final String planName;
  final String razorpaySubscriptionId;
  final String status;
  final String displayStatus;
  final bool isFinal;
  final String startReason;
  final String offerType;
  final int? upfrontAmountPaise;
  final int recurringAmountPaise;
  final String recurringAmountText;
  final String currency;
  final String frequencyText;
  final String? offerEndsAt;
  final String? firstFullChargeAt;
  final String? nextChargeAt;
  final int? nextChargeAmountPaise;
  final String? paidThrough;
  final String? accessEndsAt;
  final String? graceEndsAt;
  final String? paymentMethod;
  final bool cancelAtCycleEnd;
  final String? cancelledAt;
  final bool canCancel;
  final bool canUpdatePaymentMethod;
  final String? createdAt;

  bool get isEnded => const [
        'abandoned',
        'cancelled',
        'completed',
        'expired',
      ].contains(displayStatus);

  bool get isPendingSetup => displayStatus == 'pending_authorization';
  bool get isVerifying => displayStatus == 'verifying';
  bool get isScheduled => displayStatus == 'scheduled';
  bool get isTrialing => displayStatus == 'trialing';
  bool get isPromotional => displayStatus == 'promotional';
  bool get isActive => displayStatus == 'active';
  bool get isPastDue => displayStatus == 'past_due';
  bool get isHalted => displayStatus == 'halted';
  bool get isPaused => displayStatus == 'paused';
  bool get isCancelScheduled => displayStatus == 'cancel_scheduled';

  @override
  List<Object?> get props => [
        id,
        membershipPlanId,
        planName,
        razorpaySubscriptionId,
        status,
        displayStatus,
        isFinal,
        startReason,
        offerType,
        upfrontAmountPaise,
        recurringAmountPaise,
        recurringAmountText,
        currency,
        frequencyText,
        offerEndsAt,
        firstFullChargeAt,
        nextChargeAt,
        nextChargeAmountPaise,
        paidThrough,
        accessEndsAt,
        graceEndsAt,
        paymentMethod,
        cancelAtCycleEnd,
        cancelledAt,
        canCancel,
        canUpdatePaymentMethod,
        createdAt,
      ];
}

class AutoPayPaymentEntity extends Equatable {
  const AutoPayPaymentEntity({
    required this.id,
    required this.subscriptionId,
    required this.planName,
    required this.type,
    required this.status,
    required this.amountPaise,
    required this.amountText,
    required this.currency,
    this.method,
    this.razorpayPaymentId,
    this.paidAt,
    this.failedAt,
    this.failureCategory,
    this.failureMessage,
    this.coversFrom,
    this.coversUntil,
    this.zohoInvoiceId,
  });

  final String id;
  final String subscriptionId;
  final String planName;
  final String type; // promotional_initial, first_charge, renewal
  final String status; // captured, failed, refunded
  final int amountPaise;
  final String amountText;
  final String currency;
  final String? method;
  final String? razorpayPaymentId;
  final String? paidAt;
  final String? failedAt;
  final String? failureCategory;
  final String? failureMessage;
  final String? coversFrom;
  final String? coversUntil;
  final String? zohoInvoiceId;

  bool get isFailed => status == 'failed';
  bool get isCaptured => status == 'captured';
  bool get isRefunded => status == 'refunded';

  @override
  List<Object?> get props => [
        id,
        subscriptionId,
        planName,
        type,
        status,
        amountPaise,
        amountText,
        currency,
        method,
        razorpayPaymentId,
        paidAt,
        failedAt,
        failureCategory,
        failureMessage,
        coversFrom,
        coversUntil,
        zohoInvoiceId,
      ];
}

class AutoPayPaymentsPageEntity extends Equatable {
  const AutoPayPaymentsPageEntity({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<AutoPayPaymentEntity> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [items, currentPage, lastPage, perPage, total];
}

class AutoPayManualRenewalEligibilityEntity extends Equatable {
  const AutoPayManualRenewalEligibilityEntity({
    required this.allowed,
    this.reason,
    this.action,
    this.message,
    this.subscriptionId,
    this.nextChargeAt,
  });

  final bool allowed;
  final String? reason;
  final String? action; // cancel_autopay_first, wait
  final String? message;
  final String? subscriptionId;
  final String? nextChargeAt;

  @override
  List<Object?> get props => [
        allowed,
        reason,
        action,
        message,
        subscriptionId,
        nextChargeAt,
      ];
}
