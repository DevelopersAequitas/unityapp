import '../entities/business_card_entity.dart';
import '../repositories/scan_card_repository.dart';

class GetSavedCardsUseCase {
  final ScanCardRepository repository;

  const GetSavedCardsUseCase(this.repository);

  Future<List<BusinessCardEntity>> call({String query = ''}) =>
      repository.getSavedCards(query: query);
}
