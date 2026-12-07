import '../../domain/entities/autopay_entities.dart';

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

class AutoPayOfferModel extends AutoPayOfferEntity {
  const AutoPayOfferModel({
    required super.type,
    required super.startReason,
    super.durationDays,
    super.upfrontAmountPaise,
    super.endsAt,
  });

  factory AutoPayOfferModel.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return AutoPayOfferModel(
      type: _asString(map['type'], 'none'),
      startReason: _asString(map['start_reason'], 'immediate'),
      durationDays: _asInt(map['duration_days']),
      upfrontAmountPaise: _asInt(map['upfront_amount_paise']),
      endsAt: _asNullableString(map['ends_at']),
    );
  }
}

class AutoPayPlanModel extends AutoPayPlanEntity {
  const AutoPayPlanModel({
    required super.membershipPlanId,
    required super.planName,
    required super.currency,
    required super.recurringAmountPaise,
    required super.recurringAmountText,
    required super.gstPercent,
    required super.frequencyText,
    required super.period,
    required super.billingInterval,
    required super.planMonths,
    required super.offer,
    super.todayAmountPaise,
    super.todayNote,
    super.firstFullChargeAt,
    required super.gracePeriodDays,
    required super.allowedMethods,
    required super.termsVersion,
    super.termsText,
    required super.consentText,
    required super.quoteHash,
  });

  factory AutoPayPlanModel.fromJson(Map<String, dynamic> json) {
    final methodsRaw = json['allowed_methods'];
    final allowedMethods = methodsRaw is List
        ? methodsRaw.map((e) => e.toString()).toList()
        : const <String>[];

    return AutoPayPlanModel(
      membershipPlanId: _asString(json['membership_plan_id']),
      planName: _asString(json['plan_name']),
      currency: _asString(json['currency'], 'INR'),
      recurringAmountPaise: _asInt(json['recurring_amount_paise']) ?? 0,
      recurringAmountText: _asString(json['recurring_amount_text']),
      gstPercent: _asNum(json['gst_percent'], 18),
      frequencyText: _asString(json['frequency_text']),
      period: _asString(json['period'], 'monthly'),
      billingInterval: _asInt(json['billing_interval']) ?? 1,
      planMonths: _asInt(json['plan_months']) ?? 1,
      offer: AutoPayOfferModel.fromJson(
        (json['offer'] as Map?)?.cast<String, dynamic>(),
      ),
      todayAmountPaise: _asInt(json['today_amount_paise']),
      todayNote: _asNullableString(json['today_note']),
      firstFullChargeAt: _asNullableString(json['first_full_charge_at']),
      gracePeriodDays: _asInt(json['grace_period_days']) ?? 0,
      allowedMethods: allowedMethods,
      termsVersion: _asString(json['terms_version'], 'v1'),
      termsText: _asNullableString(json['terms_text']),
      consentText: _asString(json['consent_text']),
      quoteHash: _asString(json['quote_hash']),
    );
  }
}

class AutoPayBlockedModel extends AutoPayBlockedEntity {
  const AutoPayBlockedModel({required super.code, required super.message});

  factory AutoPayBlockedModel.fromJson(Map<String, dynamic> json) {
    return AutoPayBlockedModel(
      code: _asString(json['code']),
      message: _asString(json['message']),
    );
  }
}

class AutoPayPlansResponseModel extends AutoPayPlansResponseEntity {
  const AutoPayPlansResponseModel({
    required super.enabled,
    super.blocked,
    required super.plans,
  });

  factory AutoPayPlansResponseModel.fromJson(Map<String, dynamic> json) {
    final blockedMap = (json['blocked'] as Map?)?.cast<String, dynamic>();
    final plansRaw = json['plans'];
    final plans = plansRaw is List
        ? plansRaw
              .whereType<Map>()
              .map((e) => AutoPayPlanModel.fromJson(e.cast<String, dynamic>()))
              .toList()
        : const <AutoPayPlanModel>[];

    return AutoPayPlansResponseModel(
      enabled: _asBool(json['enabled'], false),
      blocked: blockedMap != null
          ? AutoPayBlockedModel.fromJson(blockedMap)
          : null,
      plans: plans,
    );
  }
}

class AutoPayCheckoutSessionModel extends AutoPayCheckoutSessionEntity {
  const AutoPayCheckoutSessionModel({
    required super.subscriptionId,
    required super.status,
    required super.razorpayKeyId,
    required super.razorpaySubscriptionId,
    required super.planName,
    super.todayAmountPaise,
    super.todayNote,
    required super.recurringAmountPaise,
    required super.recurringAmountText,
    required super.currency,
    required super.frequencyText,
    required super.startReason,
    required super.offerType,
    super.offerEndsAt,
    super.firstFullChargeAt,
    required super.allowedMethods,
    required super.termsVersion,
    required super.consentText,
    super.expiresAt,
    super.prefillName,
    super.prefillEmail,
    super.prefillContact,
  });

  factory AutoPayCheckoutSessionModel.fromJson(Map<String, dynamic> json) {
    final methodsRaw = json['allowed_methods'];
    final allowedMethods = methodsRaw is List
        ? methodsRaw.map((e) => e.toString()).toList()
        : const <String>[];
    final prefill = (json['prefill'] as Map?)?.cast<String, dynamic>();

    return AutoPayCheckoutSessionModel(
      subscriptionId: _asString(json['subscription_id']),
      status: _asString(json['status']),
      razorpayKeyId: _asString(json['razorpay_key_id']),
      razorpaySubscriptionId: _asString(json['razorpay_subscription_id']),
      planName: _asString(json['plan_name']),
      todayAmountPaise: _asInt(json['today_amount_paise']),
      todayNote: _asNullableString(json['today_note']),
      recurringAmountPaise: _asInt(json['recurring_amount_paise']) ?? 0,
      recurringAmountText: _asString(json['recurring_amount_text']),
      currency: _asString(json['currency'], 'INR'),
      frequencyText: _asString(json['frequency_text']),
      startReason: _asString(json['start_reason'], 'immediate'),
      offerType: _asString(json['offer_type'], 'none'),
      offerEndsAt: _asNullableString(json['offer_ends_at']),
      firstFullChargeAt: _asNullableString(json['first_full_charge_at']),
      allowedMethods: allowedMethods,
      termsVersion: _asString(json['terms_version'], 'v1'),
      consentText: _asString(json['consent_text']),
      expiresAt: _asNullableString(json['expires_at']),
      prefillName: _asNullableString(prefill?['name']),
      prefillEmail: _asNullableString(prefill?['email']),
      prefillContact: _asNullableString(prefill?['contact']),
    );
  }
}

class AutoPaySubscriptionModel extends AutoPaySubscriptionEntity {
  const AutoPaySubscriptionModel({
    required super.id,
    required super.membershipPlanId,
    required super.planName,
    required super.razorpaySubscriptionId,
    required super.status,
    required super.displayStatus,
    required super.isFinal,
    required super.startReason,
    required super.offerType,
    super.upfrontAmountPaise,
    required super.recurringAmountPaise,
    required super.recurringAmountText,
    required super.currency,
    required super.frequencyText,
    super.offerEndsAt,
    super.firstFullChargeAt,
    super.nextChargeAt,
    super.nextChargeAmountPaise,
    super.paidThrough,
    super.accessEndsAt,
    super.graceEndsAt,
    super.paymentMethod,
    required super.cancelAtCycleEnd,
    super.cancelledAt,
    required super.canCancel,
    required super.canUpdatePaymentMethod,
    super.createdAt,
  });

  factory AutoPaySubscriptionModel.fromJson(Map<String, dynamic> json) {
    return AutoPaySubscriptionModel(
      id: _asString(json['id']),
      membershipPlanId: _asString(json['membership_plan_id']),
      planName: _asString(json['plan_name']),
      razorpaySubscriptionId: _asString(json['razorpay_subscription_id']),
      status: _asString(json['status']),
      displayStatus: _asString(
        json['display_status'],
        _asString(json['status']),
      ),
      isFinal: _asBool(json['is_final'], true),
      startReason: _asString(json['start_reason'], 'immediate'),
      offerType: _asString(json['offer_type'], 'none'),
      upfrontAmountPaise: _asInt(json['upfront_amount_paise']),
      recurringAmountPaise: _asInt(json['recurring_amount_paise']) ?? 0,
      recurringAmountText: _asString(json['recurring_amount_text']),
      currency: _asString(json['currency'], 'INR'),
      frequencyText: _asString(json['frequency_text']),
      offerEndsAt: _asNullableString(json['offer_ends_at']),
      firstFullChargeAt: _asNullableString(json['first_full_charge_at']),
      nextChargeAt: _asNullableString(json['next_charge_at']),
      nextChargeAmountPaise: _asInt(json['next_charge_amount_paise']),
      paidThrough: _asNullableString(json['paid_through']),
      accessEndsAt: _asNullableString(json['access_ends_at']),
      graceEndsAt: _asNullableString(json['grace_ends_at']),
      paymentMethod: _asNullableString(json['payment_method']),
      cancelAtCycleEnd: _asBool(json['cancel_at_cycle_end'], false),
      cancelledAt: _asNullableString(json['cancelled_at']),
      canCancel: _asBool(json['can_cancel'], false),
      canUpdatePaymentMethod: _asBool(json['can_update_payment_method'], false),
      createdAt: _asNullableString(json['created_at']),
    );
  }
}

class AutoPayPaymentModel extends AutoPayPaymentEntity {
  const AutoPayPaymentModel({
    required super.id,
    required super.subscriptionId,
    required super.planName,
    required super.type,
    required super.status,
    required super.amountPaise,
    required super.amountText,
    required super.currency,
    super.method,
    super.razorpayPaymentId,
    super.paidAt,
    super.failedAt,
    super.failureCategory,
    super.failureMessage,
    super.coversFrom,
    super.coversUntil,
    super.zohoInvoiceId,
  });

  factory AutoPayPaymentModel.fromJson(Map<String, dynamic> json) {
    return AutoPayPaymentModel(
      id: _asString(json['id']),
      subscriptionId: _asString(json['subscription_id']),
      planName: _asString(json['plan_name']),
      type: _asString(json['type']),
      status: _asString(json['status']),
      amountPaise: _asInt(json['amount_paise']) ?? 0,
      amountText: _asString(json['amount_text']),
      currency: _asString(json['currency'], 'INR'),
      method: _asNullableString(json['method']),
      razorpayPaymentId: _asNullableString(json['razorpay_payment_id']),
      paidAt: _asNullableString(json['paid_at']),
      failedAt: _asNullableString(json['failed_at']),
      failureCategory: _asNullableString(json['failure_category']),
      failureMessage: _asNullableString(json['failure_message']),
      coversFrom: _asNullableString(json['covers_from']),
      coversUntil: _asNullableString(json['covers_until']),
      zohoInvoiceId: _asNullableString(json['zoho_invoice_id']),
    );
  }
}

class AutoPayPaymentsPageModel extends AutoPayPaymentsPageEntity {
  const AutoPayPaymentsPageModel({
    required super.items,
    required super.currentPage,
    required super.lastPage,
    required super.perPage,
    required super.total,
  });

  factory AutoPayPaymentsPageModel.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'];
    final items = itemsRaw is List
        ? itemsRaw
              .whereType<Map>()
              .map(
                (e) => AutoPayPaymentModel.fromJson(e.cast<String, dynamic>()),
              )
              .toList()
        : const <AutoPayPaymentModel>[];
    final pagination =
        (json['pagination'] as Map?)?.cast<String, dynamic>() ?? const {};

    return AutoPayPaymentsPageModel(
      items: items,
      currentPage: _asInt(pagination['current_page']) ?? 1,
      lastPage: _asInt(pagination['last_page']) ?? 1,
      perPage: _asInt(pagination['per_page']) ?? 20,
      total: _asInt(pagination['total']) ?? items.length,
    );
  }
}

class AutoPayManualRenewalEligibilityModel
    extends AutoPayManualRenewalEligibilityEntity {
  const AutoPayManualRenewalEligibilityModel({
    required super.allowed,
    super.reason,
    super.action,
    super.message,
    super.subscriptionId,
    super.nextChargeAt,
  });

  factory AutoPayManualRenewalEligibilityModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return AutoPayManualRenewalEligibilityModel(
      allowed: _asBool(json['allowed'], true),
      reason: _asNullableString(json['reason']),
      action: _asNullableString(json['action']),
      message: _asNullableString(json['message']),
      subscriptionId: _asNullableString(json['subscription_id']),
      nextChargeAt: _asNullableString(json['next_charge_at']),
    );
  }
}
