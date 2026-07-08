import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';

abstract class SubscriptionRepository {
  Future<List<SubscriptionPlan>> getSubscriptionPlans();
  Future<String> startCheckout(String planCode, {String? phone});
}
