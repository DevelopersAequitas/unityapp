import '../entities/business_card_entity.dart';
import '../entities/card_details.dart';
import '../repositories/scan_card_repository.dart';

class SaveMyCardUseCase {
  final ScanCardRepository repository;

  const SaveMyCardUseCase(this.repository);

  Future<BusinessCardEntity> call(String? id, CardDetails details) =>
      repository.saveMyCard(id, details);
}
