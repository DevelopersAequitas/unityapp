import '../repositories/scan_card_repository.dart';

class UpdateSavedNoteUseCase {
  final ScanCardRepository repository;

  const UpdateSavedNoteUseCase(this.repository);

  Future<void> call(String id, String note) =>
      repository.updateSavedNote(id, note);
}
