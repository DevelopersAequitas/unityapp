import 'package:unity/features/subscription/domain/repositories/subscription_repository.dart';

class StartCheckoutUseCase {
  final SubscriptionRepository repository;

  StartCheckoutUseCase(this.repository);

  Future<String> call(String planCode) async {
    return await repository.startCheckout(planCode);
  }
}
