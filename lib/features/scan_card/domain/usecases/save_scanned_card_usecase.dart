import '../entities/business_card_entity.dart';
import '../repositories/scan_card_repository.dart';

class SaveScannedCardUseCase {
  final ScanCardRepository repository;

  const SaveScannedCardUseCase(this.repository);

  Future<BusinessCardEntity> call(String slug) => repository.saveScanned(slug);
}
