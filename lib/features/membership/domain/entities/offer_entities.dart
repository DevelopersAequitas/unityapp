import 'package:equatable/equatable.dart';

class OfferApiException implements Exception {
  const OfferApiException({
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

  bool get isIneligiblePlan => errorCode == 'ineligible_plan';
  bool get isOfferNotEligible => errorCode == 'offer_not_eligible';
  bool get isAlreadySubscribed => errorCode == 'already_subscribed';
  bool get isAutopayDisabled =>
      errorCode == 'autopay_disabled' || statusCode == 503;
  bool get isMandateReauthRequired =>
      errorCode == 'mandate_reauthorization_required';

  @override
  String toString() =>
      'OfferApiException(statusCode: $statusCode, errorCode: $errorCode, message: $message)';
}

class OfferEligiblePlanEntity extends Equatable {
  const OfferEligiblePlanEntity({
    required this.id,
    required this.name,
    required this.recurringAmount,
    required this.billingCycle,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final num recurringAmount;
  final String billingCycle;
  final bool isDefault;

  @override
  List<Object?> get props => [
    id,
    name,
    recurringAmount,
    billingCycle,
    isDefault,
  ];
}

class OfferEligibilityEntity extends Equatable {
  const OfferEligibilityEntity({
    required this.eligible,
    this.reason,
    this.claimsUsed = 0,
    this.remainingClaims = 0,
  });

  final bool eligible;
  final String? reason;
  final int claimsUsed;
  final int remainingClaims;

  @override
  List<Object?> get props => [eligible, reason, claimsUsed, remainingClaims];
}

class OfferEntity extends Equatable {
  const OfferEntity({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    required this.offerType,
    required this.status,
    required this.introductoryAmount,
    required this.introductoryAmountPaise,
    required this.currency,
    required this.introductoryDuration,
    required this.durationUnit,
    required this.introductoryDurationLabel,
    this.defaultRecurringPlanId,
    required this.defaultRecurringAmount,
    required this.billingCycle,
    this.nextBillingAmount,
    this.nextBillingDate,
    required this.eligiblePlans,
    this.firstTimeOnly = false,
    this.maxClaimsPerUser = 1,
    this.termsText,
    this.eligibility,
    this.claimStatus,
  });

  final String id;
  final String name;
  final String code;
  final String? description;
  final String offerType;
  final String status;
  final num introductoryAmount;
  final int introductoryAmountPaise;
  final String currency;
  final int introductoryDuration;
  final String durationUnit;
  final String introductoryDurationLabel;
  final String? defaultRecurringPlanId;
  final num defaultRecurringAmount;
  final String billingCycle;
  final num? nextBillingAmount;
  final String? nextBillingDate;
  final List<OfferEligiblePlanEntity> eligiblePlans;
  final bool firstTimeOnly;
  final int maxClaimsPerUser;
  final String? termsText;
  final OfferEligibilityEntity? eligibility;
  final String? claimStatus;

  bool get isEligible => eligibility?.eligible ?? true;

  OfferEligiblePlanEntity? findPlan(String? planId) {
    if (eligiblePlans.isEmpty) return null;
    if (planId != null) {
      for (final p in eligiblePlans) {
        if (p.id == planId) return p;
      }
    }
    if (defaultRecurringPlanId != null) {
      for (final p in eligiblePlans) {
        if (p.id == defaultRecurringPlanId) return p;
      }
    }
    return eligiblePlans.first;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    description,
    offerType,
    status,
    introductoryAmount,
    introductoryAmountPaise,
    currency,
    introductoryDuration,
    durationUnit,
    introductoryDurationLabel,
    defaultRecurringPlanId,
    defaultRecurringAmount,
    billingCycle,
    nextBillingAmount,
    nextBillingDate,
    eligiblePlans,
    firstTimeOnly,
    maxClaimsPerUser,
    termsText,
    eligibility,
    claimStatus,
  ];
}

class OfferClaimSessionEntity extends Equatable {
  const OfferClaimSessionEntity({
    required this.offerClaimId,
    required this.offerId,
    required this.subscriptionId,
    required this.selectedPlanId,
    required this.introductoryAmount,
    required this.recurringAmount,
    required this.currency,
    required this.billingInterval,
    required this.status,
    this.nextBillingAt,
    required this.razorpayKeyId,
    required this.razorpaySubscriptionId,
    this.shortUrl,
    this.verifyEndpoint,
    this.prefillName,
    this.prefillEmail,
    this.prefillContact,
    this.allowedMethods = const [],
    this.todayAmountPaise,
    this.recurringAmountPaise,
    this.expiresAt,
  });

  final String offerClaimId;
  final String offerId;
  final String subscriptionId;
  final String selectedPlanId;
  final num introductoryAmount;
  final num recurringAmount;
  final String currency;
  final String billingInterval;
  final String status;
  final String? nextBillingAt;
  final String razorpayKeyId;
  final String razorpaySubscriptionId;
  final String? shortUrl;
  final String? verifyEndpoint;
  final String? prefillName;
  final String? prefillEmail;
  final String? prefillContact;
  final List<String> allowedMethods;
  final int? todayAmountPaise;
  final int? recurringAmountPaise;
  final String? expiresAt;

  @override
  List<Object?> get props => [
    offerClaimId,
    offerId,
    subscriptionId,
    selectedPlanId,
    introductoryAmount,
    recurringAmount,
    currency,
    billingInterval,
    status,
    nextBillingAt,
    razorpayKeyId,
    razorpaySubscriptionId,
    shortUrl,
    verifyEndpoint,
    prefillName,
    prefillEmail,
    prefillContact,
    allowedMethods,
    todayAmountPaise,
    recurringAmountPaise,
    expiresAt,
  ];
}

class MySubscriptionEntity extends Equatable {
  const MySubscriptionEntity({
    this.subscriptionId,
    this.currentMembership,
    this.currentPlan,
    this.introductoryOffer,
    this.recurringAmount,
    this.nextBillingDate,
    this.autopayStatus,
    this.mandateStatus,
    this.subscriptionStatus,
    this.displayStatus,
    this.isFinal = true,
    this.paymentMethod,
    this.membershipStartDate,
    this.membershipExpiryDate,
  });

  final String? subscriptionId;
  final String? currentMembership;
  final Map<String, dynamic>? currentPlan;
  final Map<String, dynamic>? introductoryOffer;
  final num? recurringAmount;
  final String? nextBillingDate;
  final String? autopayStatus;
  final String? mandateStatus;
  final String? subscriptionStatus;
  final String? displayStatus;
  final bool isFinal;
  final String? paymentMethod;
  final String? membershipStartDate;
  final String? membershipExpiryDate;

  bool get isVerifying =>
      !isFinal ||
      displayStatus == 'verifying' ||
      subscriptionStatus == 'verifying';

  bool get hasLiveSubscription {
    final s = (displayStatus ?? subscriptionStatus ?? autopayStatus ?? '')
        .toLowerCase();
    return const [
      'pending_authorization',
      'verifying',
      'scheduled',
      'trialing',
      'promotional',
      'authenticated',
      'active',
      'past_due',
      'halted',
      'paused',
      'cancel_scheduled',
    ].contains(s);
  }

  @override
  List<Object?> get props => [
    subscriptionId,
    currentMembership,
    currentPlan,
    introductoryOffer,
    recurringAmount,
    nextBillingDate,
    autopayStatus,
    mandateStatus,
    subscriptionStatus,
    displayStatus,
    isFinal,
    paymentMethod,
    membershipStartDate,
    membershipExpiryDate,
  ];
}
