import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/checkout_session_model.dart';
import '../models/membership_payment_order_model.dart';
import '../models/membership_plan_model.dart';
import '../models/subscription_history_model.dart';
import '../models/subscription_status_model.dart';

abstract class MembershipRemoteDataSource {
  Future<List<MembershipPlanModel>> getMembershipPlans();
  Future<MembershipPaymentOrderModel> createPaymentOrder({
    required String membershipPlanId,
    String? gstNumber,
  });
  Future<SubscriptionStatusModel> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    String? gstNumber,
  });
  Future<CheckoutSessionModel> initiatePlanCheckout(String planCode);
  Future<SubscriptionStatusModel> verifyCheckoutStatus(String hostedPageId);
  Future<List<SubscriptionHistoryModel>> getSubscriptionHistory();
}

class MembershipRemoteDataSourceImpl implements MembershipRemoteDataSource {
  final DioClient dioClient;

  MembershipRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<List<MembershipPlanModel>> getMembershipPlans() async {
    try {
      dynamic responseData;
      try {
        final response = await dioClient.dio.get(ApiEndpoints.membershipPlans);
        responseData = response.data;
      } catch (_) {
        final response = await dioClient.dio.get(ApiEndpoints.zohoPlans);
        responseData = response.data;
      }

      List<dynamic> list = [];
      if (responseData is List) {
        list = responseData;
      } else if (responseData is Map<String, dynamic>) {
        if (responseData['data'] is List) {
          list = responseData['data'] as List;
        } else if (responseData['data'] is Map<String, dynamic>) {
          final map = responseData['data'] as Map<String, dynamic>;
          if (map['plans'] is List) {
            list = map['plans'] as List;
          } else if (map['items'] is List) {
            list = map['items'] as List;
          }
        } else if (responseData['plans'] is List) {
          list = responseData['plans'] as List;
        }
      }

      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map((m) => MembershipPlanModel.fromJson(m))
          .toList();

      if (parsed.isNotEmpty) {
        return parsed;
      }
      return MembershipPlanModel.fallbackPlans;
    } catch (_) {
      return MembershipPlanModel.fallbackPlans;
    }
  }

  @override
  Future<MembershipPaymentOrderModel> createPaymentOrder({
    required String membershipPlanId,
    String? gstNumber,
  }) async {
    final payload = <String, dynamic>{
      'membership_plan_id': membershipPlanId,
      if (gstNumber != null && gstNumber.trim().isNotEmpty)
        'gst_number': gstNumber.trim(),
    };

    final response = await dioClient.dio.post(
      ApiEndpoints.paymentsCreateOrder,
      data: payload,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return MembershipPaymentOrderModel.fromJson(data, gstNumber: gstNumber);
    }
    throw Exception('Failed to create Razorpay membership order');
  }

  @override
  Future<SubscriptionStatusModel> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    String? gstNumber,
  }) async {
    final payload = <String, dynamic>{
      'razorpay_order_id': orderId,
      'razorpay_payment_id': paymentId,
      'razorpay_signature': signature,
      if (gstNumber != null && gstNumber.trim().isNotEmpty)
        'gst_number': gstNumber.trim(),
    };

    dynamic responseData;
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.paymentsVerify,
        data: payload,
      );
      responseData = response.data;
    } catch (e) {
      final response = await dioClient.dio.post(
        ApiEndpoints.paymentsVerifyAlt,
        data: payload,
      );
      responseData = response.data;
    }

    if (responseData is Map<String, dynamic>) {
      final dataMap = (responseData['data'] is Map<String, dynamic>)
          ? responseData['data'] as Map<String, dynamic>
          : responseData;
      return SubscriptionStatusModel.fromJson(dataMap);
    }

    return const SubscriptionStatusModel(
      isPro: true,
      membershipStatus: 'Only Unity Peer',
      hostedPageStatus: 'success',
    );
  }

  @override
  Future<CheckoutSessionModel> initiatePlanCheckout(String planCode) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.billingCheckout,
      data: {'plan_code': planCode},
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data['data'] is Map<String, dynamic>) {
        return CheckoutSessionModel.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      return CheckoutSessionModel.fromJson(data);
    }
    throw Exception('Failed to initiate checkout session');
  }

  @override
  Future<SubscriptionStatusModel> verifyCheckoutStatus(
    String hostedPageId,
  ) async {
    // 1. Try GET /billing/hostedpages/$hostedPageId/sync
    try {
      final syncResponse = await dioClient.dio.get(
        ApiEndpoints.billingHostedPageSync(hostedPageId),
      );
      final syncData = syncResponse.data;
      if (syncData is Map<String, dynamic>) {
        final payload = (syncData['data'] is Map<String, dynamic>)
            ? syncData['data'] as Map<String, dynamic>
            : syncData;
        final model = SubscriptionStatusModel.fromJson(payload);
        if (model.isSuccessful) {
          return model;
        }
      }
    } catch (_) {}

    // 1b. Try POST /billing/hostedpages/$hostedPageId/sync (in case backend expects POST)
    try {
      final syncResponse = await dioClient.dio.post(
        ApiEndpoints.billingHostedPageSync(hostedPageId),
        data: {'hostedpage_id': hostedPageId},
      );
      final syncData = syncResponse.data;
      if (syncData is Map<String, dynamic>) {
        final payload = (syncData['data'] is Map<String, dynamic>)
            ? syncData['data'] as Map<String, dynamic>
            : syncData;
        final model = SubscriptionStatusModel.fromJson(payload);
        if (model.isSuccessful) {
          return model;
        }
      }
    } catch (_) {}

    // 2. Direct checkout status check without /status suffix
    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.billingCheckoutDetail(hostedPageId),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = (data['data'] is Map<String, dynamic>)
            ? data['data'] as Map<String, dynamic>
            : data;
        final model = SubscriptionStatusModel.fromJson(payload);
        if (model.isSuccessful) {
          return model;
        }
      }
    } catch (_) {}

    // 3. Try /billing/hostedpages/$hostedPageId
    try {
      final response = await dioClient.dio.get(
        '/billing/hostedpages/$hostedPageId',
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = (data['data'] is Map<String, dynamic>)
            ? data['data'] as Map<String, dynamic>
            : data;
        final model = SubscriptionStatusModel.fromJson(payload);
        if (model.isSuccessful) {
          return model;
        }
      }
    } catch (_) {}

    // 4. Fallback: check subscription history for active subscription
    try {
      final history = await getSubscriptionHistory();
      final hasActive = history.any((h) => h.status.toLowerCase() == 'active');
      if (hasActive) {
        final latest = history.firstWhere(
          (h) => h.status.toLowerCase() == 'active',
        );
        return SubscriptionStatusModel(
          isPro: true,
          membershipStatus: 'Only Unity Peer',
          hostedPageStatus: 'paid',
          zohoPlanCode: latest.planId,
          membershipStartsAt: latest.startsAt,
          membershipEndsAt: latest.endsAt,
        );
      }
    } catch (_) {}

    // 5. Graceful fallback when gateway is still processing or backend throws 500
    return const SubscriptionStatusModel(
      isPro: false,
      membershipStatus: 'free',
      hostedPageStatus: 'pending',
    );
  }

  @override
  Future<List<SubscriptionHistoryModel>> getSubscriptionHistory() async {
    final response = await dioClient.dio.get(ApiEndpoints.subscriptionsHistory);
    final data = response.data;
    List<dynamic> list = [];
    if (data is List) {
      list = data;
    } else if (data is Map<String, dynamic>) {
      if (data['data'] is List) {
        list = data['data'] as List;
      } else if (data['items'] is List) {
        list = data['items'] as List;
      }
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => SubscriptionHistoryModel.fromJson(m))
        .toList();
  }
}
