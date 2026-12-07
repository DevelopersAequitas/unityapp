import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/offer_entities.dart';
import '../models/offer_models.dart';

abstract class OffersRemoteDataSource {
  Future<List<OfferEntity>> getOffers();
  Future<OfferEntity> getOfferDetail(String offerId);
  Future<OfferClaimSessionEntity> claimOffer({
    required String offerId,
    required String selectedPlanId,
    required String idempotencyKey,
    String? appVersion,
  });
  Future<Map<String, dynamic>> verifyAuthorization({
    required String subscriptionId,
    required String razorpayPaymentId,
    required String razorpaySubscriptionId,
    required String razorpaySignature,
  });
  Future<Map<String, dynamic>> changeRecurringPlan({
    required String subscriptionId,
    required String selectedPlanId,
  });
  Future<MySubscriptionEntity> getMySubscription();
  Future<Map<String, dynamic>> cancelSubscription(
    String subscriptionId, {
    String? reason,
  });
}

class OffersRemoteDataSourceImpl implements OffersRemoteDataSource {
  OffersRemoteDataSourceImpl({required this.dioClient});

  final DioClient dioClient;

  Map<String, dynamic> _extractDataMap(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      final data = responseData['data'];
      if (data is Map) return data.cast<String, dynamic>();
      return responseData;
    }
    return const <String, dynamic>{};
  }

  OfferApiException _mapDioException(DioException e) {
    final status = e.response?.statusCode ?? 0;
    final raw = e.response?.data;
    if (raw is Map) {
      final map = raw.cast<String, dynamic>();
      return OfferApiException(
        statusCode: status,
        errorCode: map['error_code']?.toString(),
        message: map['message']?.toString() ?? 'Request failed.',
        errors: map['errors'],
        data: (map['data'] as Map?)?.cast<String, dynamic>(),
      );
    }
    return OfferApiException(
      statusCode: status,
      message: e.message ?? 'Network error. Please try again.',
    );
  }

  @override
  Future<List<OfferEntity>> getOffers() async {
    try {
      final response = await dioClient.dio.get(ApiEndpoints.offers);
      final data = _extractDataMap(response.data);
      debugPrint('[Offers] GET /offers data=${jsonEncode(data)}');
      final raw = data['offers'];
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => OfferModel.fromJson(e.cast<String, dynamic>()))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<OfferEntity> getOfferDetail(String offerId) async {
    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.offerDetail(offerId),
      );
      return OfferModel.fromJson(_extractDataMap(response.data));
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<OfferClaimSessionEntity> claimOffer({
    required String offerId,
    required String selectedPlanId,
    required String idempotencyKey,
    String? appVersion,
  }) async {
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.claimOffer(offerId),
        data: {
          'selected_plan_id': selectedPlanId,
          'idempotency_key': idempotencyKey,
          'device_info': {
            'platform': Platform.isIOS ? 'ios' : 'android',
            if (appVersion != null && appVersion.isNotEmpty)
              'app_version': appVersion,
          },
        },
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return OfferClaimSessionModel.fromJson(_extractDataMap(response.data));
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> verifyAuthorization({
    required String subscriptionId,
    required String razorpayPaymentId,
    required String razorpaySubscriptionId,
    required String razorpaySignature,
  }) async {
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.autopayVerifySubscription(subscriptionId),
        data: {
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_subscription_id': razorpaySubscriptionId,
          'razorpay_signature': razorpaySignature,
        },
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return _extractDataMap(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> changeRecurringPlan({
    required String subscriptionId,
    required String selectedPlanId,
  }) async {
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.changeSubscriptionPlan(subscriptionId),
        data: {'selected_plan_id': selectedPlanId},
      );
      return _extractDataMap(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<MySubscriptionEntity> getMySubscription() async {
    try {
      final response = await dioClient.dio.get(ApiEndpoints.mySubscription);
      return MySubscriptionModel.fromJson(_extractDataMap(response.data));
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> cancelSubscription(
    String subscriptionId, {
    String? reason,
  }) async {
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.cancelOfferSubscription(subscriptionId),
        data: {
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
      return _extractDataMap(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }
}
