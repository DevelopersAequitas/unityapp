import '../repositories/scan_card_repository.dart';

class DeleteSavedCardUseCase {
  final ScanCardRepository repository;

  const DeleteSavedCardUseCase(this.repository);

  Future<void> call(String id) => repository.deleteSaved(id);
}
