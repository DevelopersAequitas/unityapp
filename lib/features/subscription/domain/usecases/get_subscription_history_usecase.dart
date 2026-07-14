import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/domain/repositories/subscription_repository.dart';

class GetSubscriptionHistoryUseCase {
  final SubscriptionRepository repository;

  GetSubscriptionHistoryUseCase(this.repository);

  Future<List<SubscriptionHistory>> call() {
    return repository.getSubscriptionHistory();
  }
}
