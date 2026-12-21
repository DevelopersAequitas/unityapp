import '../entities/business_card_entity.dart';
import '../repositories/scan_card_repository.dart';

class ResolveCardUseCase {
  final ScanCardRepository repository;

  const ResolveCardUseCase(this.repository);

  Future<BusinessCardEntity> call(String slug) => repository.resolve(slug);
}
