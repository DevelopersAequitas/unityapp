import '../../domain/entities/offer_entities.dart';

int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

num _asNum(dynamic v, [num fallback = 0]) {
  if (v == null) return fallback;
  if (v is num) return v;
  return num.tryParse(v.toString()) ?? fallback;
}

num? _asNullableNum(dynamic v) {
  if (v == null) return null;
  if (v is num) return v;
  return num.tryParse(v.toString());
}

bool _asBool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final lower = v.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

String _asString(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v.toString();

String? _asNullableString(dynamic v) =>
    v == null || v.toString().isEmpty ? null : v.toString();

class OfferEligiblePlanModel extends OfferEligiblePlanEntity {
  const OfferEligiblePlanModel({
    required super.id,
    required super.name,
    required super.recurringAmount,
    required super.billingCycle,
    super.isDefault,
  });

  factory OfferEligiblePlanModel.fromJson(Map<String, dynamic> json) {
    return OfferEligiblePlanModel(
      id: _asString(json['id']),
      name: _asString(json['name']),
      recurringAmount:
          _asNullableNum(json['recurring_amount']) ??
          (_asInt(json['recurring_amount_paise']) ?? 0) / 100,
      billingCycle: _asString(json['billing_cycle'], 'every month'),
      isDefault: _asBool(json['is_default'], false),
    );
  }
}

class OfferEligibilityModel extends OfferEligibilityEntity {
  const OfferEligibilityModel({
    required super.eligible,
    super.reason,
    super.claimsUsed,
    super.remainingClaims,
  });

  factory OfferEligibilityModel.fromJson(Map<String, dynamic> json) {
    return OfferEligibilityModel(
      eligible: _asBool(json['eligible'], true),
      reason: _asNullableString(json['reason']),
      claimsUsed: _asInt(json['claims_used']) ?? 0,
      remainingClaims: _asInt(json['remaining_claims']) ?? 0,
    );
  }
}

class OfferModel extends OfferEntity {
  const OfferModel({
    required super.id,
    required super.name,
    required super.code,
    super.description,
    required super.offerType,
    required super.status,
    required super.introductoryAmount,
    required super.introductoryAmountPaise,
    required super.currency,
    required super.introductoryDuration,
    required super.durationUnit,
    required super.introductoryDurationLabel,
    super.defaultRecurringPlanId,
    required super.defaultRecurringAmount,
    required super.billingCycle,
    super.nextBillingAmount,
    super.nextBillingDate,
    required super.eligiblePlans,
    super.firstTimeOnly,
    super.maxClaimsPerUser,
    super.termsText,
    super.eligibility,
    super.claimStatus,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    final plansRaw = json['eligible_plans'];
    final eligiblePlans = plansRaw is List
        ? plansRaw
              .whereType<Map>()
              .map(
                (e) =>
                    OfferEligiblePlanModel.fromJson(e.cast<String, dynamic>()),
              )
              .toList()
        : const <OfferEligiblePlanModel>[];

    final defaultPlan = json['default_recurring_plan'] is Map
        ? (json['default_recurring_plan'] as Map).cast<String, dynamic>()
        : null;
    final introductoryPaise = _asInt(json['introductory_amount_paise']);
    final introductoryAmount =
        _asNullableNum(json['introductory_amount']) ??
        (introductoryPaise ?? 0) / 100;
    final eligMap = (json['eligibility'] as Map?)?.cast<String, dynamic>();

    return OfferModel(
      id: _asString(json['id']),
      name: _asString(json['name']),
      code: _asString(json['code']),
      description: _asNullableString(json['description']),
      offerType: _asString(json['offer_type'], 'introductory_subscription'),
      status: _asString(json['status'], 'active'),
      introductoryAmount: introductoryAmount,
      introductoryAmountPaise:
          introductoryPaise ?? (introductoryAmount * 100).round(),
      currency: _asString(json['currency'], 'INR'),
      introductoryDuration: _asInt(json['introductory_duration']) ?? 1,
      durationUnit: _asString(json['duration_unit'], 'month'),
      introductoryDurationLabel: _asString(
        json['introductory_duration_label'],
        '1 Month',
      ),
      defaultRecurringPlanId: _asNullableString(
        json['default_recurring_plan_id'] ?? defaultPlan?['id'],
      ),
      defaultRecurringAmount:
          _asNullableNum(json['default_recurring_amount']) ??
          _asNullableNum(defaultPlan?['recurring_amount']) ??
          (_asInt(defaultPlan?['recurring_amount_paise']) ?? 0) / 100,
      billingCycle: _asString(
        json['billing_cycle'] ?? defaultPlan?['billing_cycle'],
        'every month',
      ),
      nextBillingAmount: _asNullableNum(json['next_billing_amount']),
      nextBillingDate: _asNullableString(json['next_billing_date']),
      eligiblePlans: eligiblePlans,
      firstTimeOnly: _asBool(json['first_time_only'], false),
      maxClaimsPerUser: _asInt(json['max_claims_per_user']) ?? 1,
      termsText: _asNullableString(json['terms_text']),
      eligibility: eligMap != null
          ? OfferEligibilityModel.fromJson(eligMap)
          : null,
      claimStatus: _asNullableString(json['claim_status']),
    );
  }
}

class OfferClaimSessionModel extends OfferClaimSessionEntity {
  const OfferClaimSessionModel({
    required super.offerClaimId,
    required super.offerId,
    required super.subscriptionId,
    required super.selectedPlanId,
    required super.introductoryAmount,
    required super.recurringAmount,
    required super.currency,
    required super.billingInterval,
    required super.status,
    super.nextBillingAt,
    required super.razorpayKeyId,
    required super.razorpaySubscriptionId,
    super.shortUrl,
    super.verifyEndpoint,
    super.prefillName,
    super.prefillEmail,
    super.prefillContact,
    super.allowedMethods,
    super.todayAmountPaise,
    super.recurringAmountPaise,
    super.expiresAt,
  });

  factory OfferClaimSessionModel.fromJson(Map<String, dynamic> json) {
    final init =
        (json['payment_initialization'] as Map?)?.cast<String, dynamic>() ??
        const {};
    final prefill = (init['prefill'] as Map?)?.cast<String, dynamic>();
    final mandate =
        (json['mandate_authorization'] as Map?)?.cast<String, dynamic>() ??
        const {};
    final methodsRaw = mandate['allowed_methods'];
    final allowedMethods = methodsRaw is List
        ? methodsRaw.map((e) => e.toString()).toList()
        : const <String>[];

    return OfferClaimSessionModel(
      offerClaimId: _asString(json['offer_claim_id']),
      offerId: _asString(json['offer_id']),
      subscriptionId: _asString(json['subscription_id']),
      selectedPlanId: _asString(json['selected_plan_id']),
      introductoryAmount: _asNum(json['introductory_amount']),
      recurringAmount: _asNum(json['recurring_amount']),
      currency: _asString(json['currency'], 'INR'),
      billingInterval: _asString(json['billing_interval'], 'monthly'),
      status: _asString(json['status'], 'pending'),
      nextBillingAt: _asNullableString(json['next_billing_at']),
      razorpayKeyId: _asString(
        init['razorpay_key_id'] ?? json['razorpay_key_id'],
      ),
      razorpaySubscriptionId: _asString(
        init['razorpay_subscription_id'] ?? json['razorpay_subscription_id'],
      ),
      shortUrl: _asNullableString(init['short_url']),
      verifyEndpoint: _asNullableString(init['verify_endpoint']),
      prefillName: _asNullableString(prefill?['name']),
      prefillEmail: _asNullableString(prefill?['email']),
      prefillContact: _asNullableString(prefill?['contact']),
      allowedMethods: allowedMethods,
      todayAmountPaise: _asInt(mandate['today_amount_paise']),
      recurringAmountPaise: _asInt(mandate['recurring_amount_paise']),
      expiresAt: _asNullableString(mandate['expires_at']),
    );
  }
}

class MySubscriptionModel extends MySubscriptionEntity {
  const MySubscriptionModel({
    super.subscriptionId,
    super.currentMembership,
    super.currentPlan,
    super.introductoryOffer,
    super.recurringAmount,
    super.nextBillingDate,
    super.autopayStatus,
    super.mandateStatus,
    super.subscriptionStatus,
    super.displayStatus,
    super.isFinal,
    super.paymentMethod,
    super.membershipStartDate,
    super.membershipExpiryDate,
  });

  factory MySubscriptionModel.fromJson(Map<String, dynamic> json) {
    final currentPlan = (json['current_plan'] as Map?)?.cast<String, dynamic>();
    return MySubscriptionModel(
      subscriptionId: _asNullableString(json['subscription_id'] ?? json['id']),
      currentMembership: _asNullableString(json['current_membership']),
      currentPlan: currentPlan,
      introductoryOffer: (json['introductory_offer'] as Map?)
          ?.cast<String, dynamic>(),
      recurringAmount: _asNullableNum(json['recurring_amount']),
      nextBillingDate: _asNullableString(json['next_billing_date']),
      autopayStatus: _asNullableString(json['autopay_status']),
      mandateStatus: _asNullableString(json['mandate_status']),
      subscriptionStatus: _asNullableString(json['subscription_status']),
      displayStatus: _asNullableString(json['display_status']),
      isFinal: _asBool(json['is_final'], true),
      paymentMethod: _asNullableString(json['payment_method']),
      membershipStartDate: _asNullableString(json['membership_start_date']),
      membershipExpiryDate: _asNullableString(json['membership_expiry_date']),
    );
  }
}
