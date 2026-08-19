import 'package:unity/features/subscription/domain/repositories/subscription_repository.dart';

class CreatePaymentOrderUseCase {
  final SubscriptionRepository repository;

  CreatePaymentOrderUseCase(this.repository);

  Future<Map<String, dynamic>> call(String membershipPlanId) {
    return repository.createPaymentOrder(membershipPlanId);
  }
}
