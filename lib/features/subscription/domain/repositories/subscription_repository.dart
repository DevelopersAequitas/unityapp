import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';

abstract class SubscriptionRepository {
  Future<List<SubscriptionPlan>> getSubscriptionPlans();
  Future<Map<String, dynamic>> createPaymentOrder(String membershipPlanId);
  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });
  Future<List<SubscriptionHistory>> getSubscriptionHistory();
  Future<String> startCheckout(String planCode, {String? phone});
}
