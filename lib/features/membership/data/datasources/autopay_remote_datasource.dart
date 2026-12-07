import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/autopay_entities.dart';
import '../models/autopay_models.dart';

abstract class AutoPayRemoteDataSource {
  Future<AutoPayPlansResponseEntity> getPlans();
  Future<AutoPayPlanEntity> getPlan(String planId);
  Future<AutoPayCheckoutSessionEntity> createSubscription({
    required String membershipPlanId,
    required String quoteHash,
    required String termsVersion,
    required String idempotencyKey,
    String? appVersion,
  });
  Future<AutoPaySubscriptionEntity> verifySubscription({
    required String subscriptionId,
    required String razorpayPaymentId,
    required String razorpaySubscriptionId,
    required String razorpaySignature,
  });
  Future<AutoPaySubscriptionEntity?> getCurrentSubscription();
  Future<AutoPaySubscriptionEntity> getSubscription(String subscriptionId);
  Future<AutoPaySubscriptionEntity> cancelSubscription(
    String subscriptionId, {
    String? reason,
  });
  Future<String> getPaymentMethodLink(String subscriptionId);
  Future<AutoPayManualRenewalEligibilityEntity> getManualRenewalEligibility();
  Future<AutoPayPaymentsPageEntity> getPayments({
    int page = 1,
    int perPage = 20,
  });
  Future<AutoPayPaymentEntity> getPayment(String paymentId);
}

class AutoPayRemoteDataSourceImpl implements AutoPayRemoteDataSource {
  AutoPayRemoteDataSourceImpl({required this.dioClient});

  final DioClient dioClient;

  Map<String, dynamic> _extractDataMap(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      final data = responseData['data'];
      if (data is Map) return data.cast<String, dynamic>();
      return responseData;
    }
    return const <String, dynamic>{};
  }

  AutoPayException _mapDioException(DioException e) {
    final status = e.response?.statusCode ?? 0;
    final raw = e.response?.data;
    if (raw is Map) {
      final map = raw.cast<String, dynamic>();
      return AutoPayException(
        statusCode: status,
        errorCode: map['error_code']?.toString(),
        message: map['message']?.toString() ?? 'Request failed.',
        errors: map['errors'],
        data: (map['data'] as Map?)?.cast<String, dynamic>(),
      );
    }
    return AutoPayException(
      statusCode: status,
      message: e.message ?? 'Network error. Please try again.',
    );
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await dioClient.dio.get(
        path,
        queryParameters: queryParameters,
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return _extractDataMap(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dioClient.dio.post(
        path,
        data: data,
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return _extractDataMap(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<AutoPayPlansResponseEntity> getPlans() async {
    final data = await _get(ApiEndpoints.autopayPlans);
    debugPrint('[AutoPay] GET /autopay/plans data=${jsonEncode(data)}');
    return AutoPayPlansResponseModel.fromJson(data);
  }

  @override
  Future<AutoPayPlanEntity> getPlan(String planId) async {
    final data = await _get(ApiEndpoints.autopayPlanDetail(planId));
    return AutoPayPlanModel.fromJson(data);
  }

  @override
  Future<AutoPayCheckoutSessionEntity> createSubscription({
    required String membershipPlanId,
    required String quoteHash,
    required String termsVersion,
    required String idempotencyKey,
    String? appVersion,
  }) async {
    final body = <String, dynamic>{
      'membership_plan_id': membershipPlanId,
      'quote_hash': quoteHash,
      'terms_version': termsVersion,
      'consent_accepted': true,
      'idempotency_key': idempotencyKey,
      'device_info': {
        'platform': Platform.isIOS ? 'ios' : 'android',
        if (appVersion != null && appVersion.isNotEmpty)
          'app_version': appVersion,
      },
    };
    final data = await _post(ApiEndpoints.autopaySubscriptions, data: body);
    return AutoPayCheckoutSessionModel.fromJson(data);
  }

  @override
  Future<AutoPaySubscriptionEntity> verifySubscription({
    required String subscriptionId,
    required String razorpayPaymentId,
    required String razorpaySubscriptionId,
    required String razorpaySignature,
  }) async {
    final data = await _post(
      ApiEndpoints.autopayVerifySubscription(subscriptionId),
      data: {
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_subscription_id': razorpaySubscriptionId,
        'razorpay_signature': razorpaySignature,
      },
    );
    return AutoPaySubscriptionModel.fromJson(data);
  }

  @override
  Future<AutoPaySubscriptionEntity?> getCurrentSubscription() async {
    final data = await _get(ApiEndpoints.autopayCurrentSubscription);
    debugPrint(
      '[AutoPay] GET /autopay/subscriptions/current data=${jsonEncode(data)}',
    );
    final subMap = (data['subscription'] as Map?)?.cast<String, dynamic>();
    if (subMap == null) return null;
    return AutoPaySubscriptionModel.fromJson(subMap);
  }

  @override
  Future<AutoPaySubscriptionEntity> getSubscription(
    String subscriptionId,
  ) async {
    final data = await _get(
      ApiEndpoints.autopaySubscriptionDetail(subscriptionId),
    );
    return AutoPaySubscriptionModel.fromJson(data);
  }

  @override
  Future<AutoPaySubscriptionEntity> cancelSubscription(
    String subscriptionId, {
    String? reason,
  }) async {
    final data = await _post(
      ApiEndpoints.autopayCancelSubscription(subscriptionId),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return AutoPaySubscriptionModel.fromJson(data);
  }

  @override
  Future<String> getPaymentMethodLink(String subscriptionId) async {
    final data = await _get(
      ApiEndpoints.autopayPaymentMethodLink(subscriptionId),
    );
    return data['url']?.toString() ?? '';
  }

  @override
  Future<AutoPayManualRenewalEligibilityEntity>
  getManualRenewalEligibility() async {
    final data = await _get(ApiEndpoints.autopayManualRenewalEligibility);
    return AutoPayManualRenewalEligibilityModel.fromJson(data);
  }

  @override
  Future<AutoPayPaymentsPageEntity> getPayments({
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await _get(
      ApiEndpoints.autopayPayments,
      queryParameters: {'page': page, 'per_page': perPage.clamp(1, 50)},
    );
    return AutoPayPaymentsPageModel.fromJson(data);
  }

  @override
  Future<AutoPayPaymentEntity> getPayment(String paymentId) async {
    final data = await _get(ApiEndpoints.autopayPaymentDetail(paymentId));
    return AutoPayPaymentModel.fromJson(data);
  }
}
