import 'package:http/http.dart' as http;
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:unity/features/subscription/data/datasources/subscription_remote_datasource.dart';
import 'package:unity/services/api_service.dart';

class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final SubscriptionRemoteDataSource remoteDataSource;
  final ApiService _apiService = ApiService();

  SubscriptionRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<SubscriptionPlan>> getSubscriptionPlans() async {
    try {
      return await remoteDataSource.getSubscriptionPlans();
    } on http.Response catch (response) {
      final extracted = _apiService.extractErrorMessage(response);
      throw Exception(extracted);
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        throw Exception('Load plans error: $e');
      } else {
        throw Exception('Unable to load subscription plans. Please check your connection and try again.');
      }
    }
  }

  @override
  Future<Map<String, dynamic>> createPaymentOrder(String membershipPlanId) async {
    try {
      return await remoteDataSource.createPaymentOrder(membershipPlanId);
    } on http.Response catch (response) {
      final extracted = _apiService.extractErrorMessage(response);
      throw Exception(extracted);
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        throw Exception('Create order error: $e');
      } else {
        throw Exception('Unable to create payment order. Please try again.');
      }
    }
  }

  @override
  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      return await remoteDataSource.verifyPayment(
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
      );
    } on http.Response catch (response) {
      final extracted = _apiService.extractErrorMessage(response);
      throw Exception(extracted);
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        throw Exception('Verify payment error: $e');
      } else {
        throw Exception('Unable to verify payment. Please contact support.');
      }
    }
  }

  @override
  Future<String> startCheckout(String planCode, {String? phone}) async {
    try {
      return await remoteDataSource.startCheckout(planCode, phone: phone);
    } on http.Response catch (response) {
      final extracted = _apiService.extractErrorMessage(response);
      throw Exception(extracted);
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        throw Exception('Checkout error: $e');
      } else {
        throw Exception('Unable to start checkout. Please try again later.');
      }
    }
  }

  @override
  Future<List<SubscriptionHistory>> getSubscriptionHistory() async {
    try {
      return await remoteDataSource.getSubscriptionHistory();
    } on http.Response catch (response) {
      final extracted = _apiService.extractErrorMessage(response);
      throw Exception(extracted);
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        throw Exception('History load error: $e');
      } else {
        throw Exception('Unable to load subscription history. Please try again.');
      }
    }
  }
}
