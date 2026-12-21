import '../entities/business_card_entity.dart';
import '../entities/card_details.dart';
import '../repositories/scan_card_repository.dart';
import '../utils/card_duplicates.dart';

/// Looks through the saved cards for the one this card repeats.
class FindDuplicateCardUseCase {
  final ScanCardRepository repository;

  const FindDuplicateCardUseCase(this.repository);

  Future<BusinessCardEntity?> call(
    CardDetails details, {
    String slug = '',
  }) async {
    final saved = await repository.getSavedCards();
    return CardDuplicates.find(details, saved, slug: slug);
  }
}
