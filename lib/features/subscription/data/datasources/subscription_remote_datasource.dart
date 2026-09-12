import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/subscription/data/models/subscription_plan_model.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';

abstract class SubscriptionRemoteDataSource {
  Future<List<SubscriptionPlanModel>> getSubscriptionPlans();
  Future<Map<String, dynamic>> createPaymentOrder(String membershipPlanId);
  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });
  Future<List<SubscriptionHistory>> getSubscriptionHistory();
  Future<String> startCheckout(String planCode, {String? phone});
}

class SubscriptionRemoteDataSourceImpl implements SubscriptionRemoteDataSource {
  final ApiService apiService;

  SubscriptionRemoteDataSourceImpl({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  @override
  Future<List<SubscriptionPlanModel>> getSubscriptionPlans() async {
    http.Response? response;
    if (AppEnvironment.product == Product.fampreneur) {
      try {
        final r1 = await apiService.get('/membership-plans', requiresAuth: false);
        if (r1.statusCode == 200) {
          response = r1;
        }
      } catch (_) {}

      if (response == null) {
        response = await apiService.get('/zoho/plans', requiresAuth: true);
      }
    } else {
      try {
        final r1 = await apiService.get('/zoho/plans', requiresAuth: true);
        if (r1.statusCode == 200) {
          response = r1;
        }
      } catch (_) {}

      if (response == null) {
        response = await apiService.get('/membership-plans', requiresAuth: false);
      }
    }

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rawData = body['data'];
      List<dynamic> plans = [];
      if (rawData is List) {
        plans = rawData;
      } else if (rawData is Map && rawData['plans'] is List) {
        plans = rawData['plans'] as List;
      }

      final result = plans
          .whereType<Map<String, dynamic>>()
          .map((p) => SubscriptionPlanModel.fromJson(p))
          .toList();

      result.sort((a, b) {
        if (a.isFree != b.isFree) return a.isFree ? -1 : 1;
        if (a.sortOrder != b.sortOrder && a.sortOrder > 0 && b.sortOrder > 0) {
          return a.sortOrder.compareTo(b.sortOrder);
        }
        final aMonths = a.durationMonths > 0
            ? a.durationMonths
            : (a.durationDays > 0 ? (a.durationDays / 30).round() : 0);
        final bMonths = b.durationMonths > 0
            ? b.durationMonths
            : (b.durationDays > 0 ? (b.durationDays / 30).round() : 0);
        if (aMonths != bMonths) return aMonths.compareTo(bMonths);
        return a.price.compareTo(b.price);
      });

      return result;
    } else {
      throw response;
    }
  }

  @override
  Future<Map<String, dynamic>> createPaymentOrder(String membershipPlanId) async {
    final response = await apiService.post(
      '/payments/create-order',
      requiresAuth: true,
      body: {
        'membership_plan_id': membershipPlanId,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body.containsKey('data') && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
      return body;
    } else {
      throw response;
    }
  }

  @override
  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await apiService.post(
      '/payments/verify',
      requiresAuth: true,
      body: {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body.containsKey('data') && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
      return body;
    } else {
      throw response;
    }
  }

  @override
  Future<List<SubscriptionHistory>> getSubscriptionHistory() async {
    http.Response? response;
    if (AppEnvironment.product == Product.fampreneur) {
      try {
        final r1 = await apiService.get('/my/invoices', requiresAuth: true);
        if (r1.statusCode == 200) {
          response = r1;
        }
      } catch (_) {}

      if (response == null) {
        response = await apiService.get('/billing/subscriptions-history', requiresAuth: true);
      }
    } else {
      try {
        final r1 = await apiService.get('/billing/subscriptions-history', requiresAuth: true);
        if (r1.statusCode == 200) {
          response = r1;
        }
      } catch (_) {}

      if (response == null) {
        response = await apiService.get('/my/invoices', requiresAuth: true);
      }
    }

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rawData = body['data'];
      List<dynamic> historyList = [];
      if (rawData is List) {
        historyList = rawData;
      } else if (rawData is Map && rawData['data'] is List) {
        historyList = rawData['data'] as List;
      }

      return historyList
          .whereType<Map<String, dynamic>>()
          .map((item) => SubscriptionHistory.fromJson(item))
          .toList();
    } else {
      throw response;
    }
  }

  @override
  Future<String> startCheckout(String planCode, {String? phone}) async {
    if (AppEnvironment.product == Product.fampreneur) {
      final orderData = await createPaymentOrder(planCode);
      return orderData['order_id']?.toString() ?? '';
    }

    // OLD Flow for Greenpreneur and Peers
    if (phone != null && phone.isNotEmpty) {
      try {
        await apiService.put(
          '/profile',
          requiresAuth: true,
          body: {'phone': phone},
        );
      } catch (_) {}
    }

    final response = await apiService.post(
      '/billing/checkout',
      requiresAuth: true,
      body: {
        'plan_code': planCode,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>?;
      final checkoutUrl = data?['checkout_url']?.toString().trim();

      if (checkoutUrl == null || checkoutUrl.isEmpty) {
        throw Exception('Checkout URL missing in server response.');
      }
      return checkoutUrl;
    } else {
      throw response;
    }
  }
}
