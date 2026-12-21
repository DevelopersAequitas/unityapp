import '../../features/scan_card/data/datasources/scan_card_remote_datasource.dart';
import '../../features/scan_card/data/repositories_impl/scan_card_repository_impl.dart';
import '../../features/scan_card/domain/usecases/delete_my_card_usecase.dart';
import '../../features/scan_card/domain/usecases/delete_saved_card_usecase.dart';
import '../../features/scan_card/domain/usecases/find_duplicate_card_usecase.dart';
import '../../features/scan_card/domain/usecases/get_my_cards_usecase.dart';
import '../../features/scan_card/domain/usecases/read_card_photo_usecase.dart';
import '../../features/scan_card/domain/usecases/get_saved_cards_usecase.dart';
import '../../features/scan_card/domain/usecases/resolve_card_usecase.dart';
import '../../features/scan_card/domain/usecases/save_manual_card_usecase.dart';
import '../../features/scan_card/domain/usecases/save_my_card_usecase.dart';
import '../../features/scan_card/domain/usecases/save_scanned_card_usecase.dart';
import '../../features/scan_card/domain/usecases/update_saved_note_usecase.dart';
import '../network/dio_client.dart';

/// Composition root of Scan Card, kept apart from `AppDependencies`.
class ScanCardDependencies {
  final GetMyCardsUseCase getMyCards;
  final SaveMyCardUseCase saveMyCard;
  final DeleteMyCardUseCase deleteMyCard;
  final GetSavedCardsUseCase getSavedCards;
  final ResolveCardUseCase resolveCard;
  final SaveScannedCardUseCase saveScanned;
  final SaveManualCardUseCase saveManual;
  final UpdateSavedNoteUseCase updateNote;
  final DeleteSavedCardUseCase deleteSaved;
  final FindDuplicateCardUseCase findDuplicate;
  final ReadCardPhotoUseCase readCardPhoto;

  const ScanCardDependencies._({
    required this.getMyCards,
    required this.saveMyCard,
    required this.deleteMyCard,
    required this.getSavedCards,
    required this.resolveCard,
    required this.saveScanned,
    required this.saveManual,
    required this.updateNote,
    required this.deleteSaved,
    required this.findDuplicate,
    required this.readCardPhoto,
  });

  factory ScanCardDependencies.create(DioClient dioClient) {
    final repository = ScanCardRepositoryImpl(
      remote: ScanCardRemoteDataSourceImpl(dioClient: dioClient),
    );
    return ScanCardDependencies._(
      getMyCards: GetMyCardsUseCase(repository),
      saveMyCard: SaveMyCardUseCase(repository),
      deleteMyCard: DeleteMyCardUseCase(repository),
      getSavedCards: GetSavedCardsUseCase(repository),
      resolveCard: ResolveCardUseCase(repository),
      saveScanned: SaveScannedCardUseCase(repository),
      saveManual: SaveManualCardUseCase(repository),
      updateNote: UpdateSavedNoteUseCase(repository),
      deleteSaved: DeleteSavedCardUseCase(repository),
      findDuplicate: FindDuplicateCardUseCase(repository),
      readCardPhoto: ReadCardPhotoUseCase(repository),
    );
  }
}
