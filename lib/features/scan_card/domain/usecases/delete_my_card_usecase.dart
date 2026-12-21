import '../repositories/scan_card_repository.dart';

class DeleteMyCardUseCase {
  final ScanCardRepository repository;

  const DeleteMyCardUseCase(this.repository);

  Future<void> call(String id) => repository.deleteMyCard(id);
}
