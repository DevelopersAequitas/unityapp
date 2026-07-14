import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/subscription/data/models/subscription_plan_model.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';

abstract class SubscriptionRemoteDataSource {
  Future<List<SubscriptionPlanModel>> getSubscriptionPlans();
  Future<String> startCheckout(String planCode, {String? phone});
  Future<List<SubscriptionHistory>> getSubscriptionHistory();
}

class SubscriptionRemoteDataSourceImpl implements SubscriptionRemoteDataSource {
  final ApiService apiService;

  SubscriptionRemoteDataSourceImpl({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  @override
  Future<List<SubscriptionPlanModel>> getSubscriptionPlans() async {
    const allowedPlanCodes = {'012', '013', '014', '015'};
    
    final response = await apiService.get('/zoho/plans', requiresAuth: true);

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rawData = body['data'];
      List<dynamic> plans = [];
      if (rawData is List) {
        plans = rawData;
      } else if (rawData is Map && rawData['plans'] is List) {
        plans = rawData['plans'] as List;
      }

      return plans
          .whereType<Map<String, dynamic>>()
          .where(
            (p) =>
                (p['status'] ?? '').toString().toLowerCase() == 'active' &&
                allowedPlanCodes.contains(
                  p['plan_code']?.toString().trim() ?? '',
                ),
          )
          .map((p) => SubscriptionPlanModel.fromJson(p))
          .toList();
    } else {
      throw response;
    }
  }

  @override
  Future<String> startCheckout(String planCode, {String? phone}) async {
    // If a phone is supplied, try updating the user profile in background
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

  @override
  Future<List<SubscriptionHistory>> getSubscriptionHistory() async {
    final response = await apiService.get('/billing/subscriptions-history', requiresAuth: true);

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
}
