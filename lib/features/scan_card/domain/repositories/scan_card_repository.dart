import '../entities/business_card_entity.dart';
import '../entities/card_details.dart';
import '../entities/scanned_card.dart';

abstract class ScanCardRepository {
  Future<List<BusinessCardEntity>> getMyCards();

  /// Creates a card, or changes the one with [id].
  Future<BusinessCardEntity> saveMyCard(String? id, CardDetails details);

  Future<void> deleteMyCard(String id);

  Future<List<BusinessCardEntity>> getSavedCards({String query = ''});

  /// Reads a card by its code without saving it.
  Future<BusinessCardEntity> resolve(String slug);

  /// Saves a card found by its code, from a scanned QR.
  Future<BusinessCardEntity> saveScanned(String slug);

  /// Saves a card typed in or read from a vCard QR.
  Future<BusinessCardEntity> saveManual(
    CardDetails details, {
    String note = '',
    CardSource source = CardSource.manual,
  });

  /// Saves the member's private note on a saved card. It is kept on the phone,
  /// and sent to the server when the server can be reached.
  Future<void> updateSavedNote(String id, String note);

  Future<void> deleteSaved(String id);

  /// Reads a photo of a business card with PG Genie and returns a draft of
  /// its details. An empty draft means the picture was not a readable card.
  Future<ScannedCard> readCardPhoto(String imagePath);
}
