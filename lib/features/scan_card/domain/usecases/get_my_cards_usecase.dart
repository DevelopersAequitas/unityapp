import '../entities/business_card_entity.dart';
import '../repositories/scan_card_repository.dart';

class GetMyCardsUseCase {
  final ScanCardRepository repository;

  const GetMyCardsUseCase(this.repository);

  Future<List<BusinessCardEntity>> call() => repository.getMyCards();
}
