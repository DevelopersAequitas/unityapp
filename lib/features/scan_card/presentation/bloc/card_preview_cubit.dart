import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/usecases/delete_saved_card_usecase.dart';
import '../../domain/usecases/find_duplicate_card_usecase.dart';
import '../../domain/usecases/resolve_card_usecase.dart';
import '../../domain/usecases/save_manual_card_usecase.dart';
import '../../domain/usecases/save_scanned_card_usecase.dart';
import '../../domain/utils/card_link.dart';
import '../../domain/utils/card_vcard.dart';
import 'card_preview_state.dart';

export 'card_preview_state.dart';

/// What a scanned code holds, shown before anything is saved. A Peers card
/// link is looked up on the server; a vCard QR is read on the phone. A card
/// the member already has is not saved again without asking.
class CardPreviewCubit extends Cubit<CardPreviewState> {
  final ResolveCardUseCase _resolve;
  final SaveScannedCardUseCase _saveScanned;
  final SaveManualCardUseCase _saveManual;
  final FindDuplicateCardUseCase _findDuplicate;
  final DeleteSavedCardUseCase _deleteSaved;

  CardPreviewCubit({
    required ResolveCardUseCase resolveCard,
    required SaveScannedCardUseCase saveScanned,
    required SaveManualCardUseCase saveManual,
    required FindDuplicateCardUseCase findDuplicate,
    required DeleteSavedCardUseCase deleteSaved,
  }) : _resolve = resolveCard,
       _saveScanned = saveScanned,
       _saveManual = saveManual,
       _findDuplicate = findDuplicate,
       _deleteSaved = deleteSaved,
       super(const CardPreviewState());

  Future<void> start(String raw) async {
    final slug = CardLink.slugFrom(raw);
    final details = CardVCard.parse(raw);
    if (slug != null) {
      try {
        final card = await _resolve(slug);
        emit(CardPreviewState(status: CardPreviewStatus.ready, card: card));
      } catch (e, st) {
        emit(_failed(AppErrorHandler.getDisplayMessage(e, st)));
      }
    } else if (details != null) {
      emit(
        CardPreviewState(
          status: CardPreviewStatus.ready,
          card: BusinessCardEntity(
            id: '',
            slug: '',
            details: details,
            source: CardSource.scanned,
          ),
        ),
      );
    } else {
      emit(_failed('This code is not a business card.'));
    }
  }

  /// Saves the card. Unless [force] is set, a card the member already has is
  /// not saved again: the screen is asked what to do first.
  Future<void> save({bool force = false}) async {
    final card = state.card;
    if (card == null ||
        card.isMine ||
        state.status != CardPreviewStatus.ready) {
      return;
    }
    if (!force) {
      BusinessCardEntity? existing;
      try {
        existing = await _findDuplicate(card.details, slug: card.slug);
      } catch (_) {
        // If the list cannot be read, save anyway rather than block the member.
      }
      if (existing != null) {
        emit(
          CardPreviewState(
            status: CardPreviewStatus.duplicate,
            card: card,
            existing: existing,
          ),
        );
        return;
      }
    }
    emit(CardPreviewState(status: CardPreviewStatus.saving, card: card));
    try {
      final saved = card.slug.isNotEmpty
          ? await _saveScanned(card.slug)
          : await _saveManual(card.details, source: CardSource.scanned);
      emit(CardPreviewState(status: CardPreviewStatus.saved, card: saved));
    } catch (e, st) {
      emit(
        CardPreviewState(
          status: CardPreviewStatus.ready,
          card: card,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  /// The member chose to replace the saved card: it is removed, then this one
  /// is saved in its place.
  Future<void> replace() async {
    final old = state.existing;
    final card = state.card;
    if (old == null || card == null) return;
    emit(CardPreviewState(status: CardPreviewStatus.saving, card: card));
    try {
      await _deleteSaved(old.id);
    } catch (e, st) {
      emit(
        CardPreviewState(
          status: CardPreviewStatus.ready,
          card: card,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
      return;
    }
    emit(CardPreviewState(status: CardPreviewStatus.ready, card: card));
    await save(force: true);
  }

  /// The member chose to cancel: the card stays on screen, unsaved.
  void dismissDuplicate() =>
      emit(CardPreviewState(status: CardPreviewStatus.ready, card: state.card));

  CardPreviewState _failed(String message) =>
      CardPreviewState(status: CardPreviewStatus.failed, error: message);
}
