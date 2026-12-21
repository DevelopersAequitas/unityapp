import '../entities/scanned_card.dart';
import '../repositories/scan_card_repository.dart';

/// A photo of a card in, a draft of its details out, read by PG Genie.
class ReadCardPhotoUseCase {
  final ScanCardRepository repository;

  const ReadCardPhotoUseCase(this.repository);

  Future<ScannedCard> call(String imagePath) =>
      repository.readCardPhoto(imagePath);
}
