import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/usecases/delete_saved_card_usecase.dart';
import '../../domain/usecases/find_duplicate_card_usecase.dart';
import '../../domain/usecases/save_manual_card_usecase.dart';
import '../../domain/usecases/save_my_card_usecase.dart';

enum CardEditorStatus { editing, saving, saved, failed, duplicate }

class CardEditorState extends Equatable {
  final CardEditorStatus status;
  final String? error;

  /// The saved card this one repeats, while the member decides what to do.
  final BusinessCardEntity? existing;

  const CardEditorState({
    this.status = CardEditorStatus.editing,
    this.error,
    this.existing,
  });

  @override
  List<Object?> get props => [status, error, existing];
}

/// Saves one card form: the member's own card (new or changed), or a card
/// from someone else typed in by hand.
class CardEditorCubit extends Cubit<CardEditorState> {
  final SaveMyCardUseCase _saveMine;
  final SaveManualCardUseCase _saveManual;
  final FindDuplicateCardUseCase _findDuplicate;
  final DeleteSavedCardUseCase _deleteSaved;

  /// Null for a new card.
  final String? id;

  /// True for the member's own card, false for a contact typed in.
  final bool isMine;

  CardEditorCubit({
    required SaveMyCardUseCase saveMine,
    required SaveManualCardUseCase saveManual,
    required FindDuplicateCardUseCase findDuplicate,
    required DeleteSavedCardUseCase deleteSaved,
    required this.isMine,
    this.id,
  }) : _saveMine = saveMine,
       _saveManual = saveManual,
       _findDuplicate = findDuplicate,
       _deleteSaved = deleteSaved,
       super(const CardEditorState());

  /// Saves the form. For a contact typed in by hand, a card the member
  /// already has is not saved again unless [force] is set: the screen is
  /// asked what to do first.
  Future<void> submit(
    CardDetails details, {
    String note = '',
    bool force = false,
  }) async {
    if (!details.isValid || state.status == CardEditorStatus.saving) return;
    if (!isMine && !force) {
      BusinessCardEntity? existing;
      try {
        existing = await _findDuplicate(details);
      } catch (_) {
        // If the list cannot be read, save anyway rather than block the member.
      }
      if (existing != null) {
        emit(
          CardEditorState(
            status: CardEditorStatus.duplicate,
            existing: existing,
          ),
        );
        return;
      }
    }
    emit(const CardEditorState(status: CardEditorStatus.saving));
    try {
      final BusinessCardEntity _ = isMine
          ? await _saveMine(id, details)
          : await _saveManual(details, note: note);
      emit(const CardEditorState(status: CardEditorStatus.saved));
    } catch (e, st) {
      emit(
        CardEditorState(
          status: CardEditorStatus.failed,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  /// The member chose to replace the saved card: it is removed, then this
  /// one is saved in its place.
  Future<void> replaceExisting(CardDetails details, {String note = ''}) async {
    final old = state.existing;
    if (old == null) return;
    emit(const CardEditorState(status: CardEditorStatus.saving));
    try {
      await _deleteSaved(old.id);
    } catch (e, st) {
      emit(
        CardEditorState(
          status: CardEditorStatus.failed,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
      return;
    }
    emit(const CardEditorState());
    await submit(details, note: note, force: true);
  }

  /// The member chose to cancel: the form stays as it was.
  void dismissDuplicate() => emit(const CardEditorState());
}
