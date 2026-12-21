import '../entities/business_card_entity.dart';
import '../entities/card_details.dart';
import '../repositories/scan_card_repository.dart';

class SaveManualCardUseCase {
  final ScanCardRepository repository;

  const SaveManualCardUseCase(this.repository);

  Future<BusinessCardEntity> call(
    CardDetails details, {
    String note = '',
    CardSource source = CardSource.manual,
  }) => repository.saveManual(details, note: note, source: source);
}
