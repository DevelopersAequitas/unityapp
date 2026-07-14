import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';

import 'package:unity/features/subscription/domain/entities/subscription_history.dart';

abstract class SubscriptionRepository {
  Future<List<SubscriptionPlan>> getSubscriptionPlans();
  Future<String> startCheckout(String planCode, {String? phone});
  Future<List<SubscriptionHistory>> getSubscriptionHistory();
}
