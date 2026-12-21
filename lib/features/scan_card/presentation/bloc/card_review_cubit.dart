import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/usecases/delete_saved_card_usecase.dart';
import '../../domain/usecases/find_duplicate_card_usecase.dart';
import '../../domain/usecases/save_manual_card_usecase.dart';
import '../../domain/utils/card_validator.dart';
import '../utils/card_after_save.dart';
import '../utils/card_follow_up.dart';
import 'card_review_state.dart';

export '../utils/card_after_save.dart' show CardFollowUpTask, CardPhoneSave;
export 'card_review_state.dart';

/// Checks and saves a scanned card. The contact is the main job: if the
/// reminder or the phone contact fails afterwards, the contact stays saved and
/// the member is told what did not work.
class CardReviewCubit extends Cubit<CardReviewState> {
  final SaveManualCardUseCase _save;
  final FindDuplicateCardUseCase _findDuplicate;
  final DeleteSavedCardUseCase _deleteSaved;
  final CardFollowUpTask _followUpTask;
  final CardPhoneSave _phoneSave;

  CardReviewCubit({
    required SaveManualCardUseCase save,
    required FindDuplicateCardUseCase findDuplicate,
    required DeleteSavedCardUseCase deleteSaved,
    required CardFollowUpTask followUpTask,
    required CardPhoneSave phoneSave,
  }) : _save = save,
       _findDuplicate = findDuplicate,
       _deleteSaved = deleteSaved,
       _followUpTask = followUpTask,
       _phoneSave = phoneSave,
       super(const CardReviewState());

  /// Saves the details. Unless [force] is set, a card already in the list is
  /// not saved again: the screen is asked what to do first.
  Future<void> submit(
    CardDetails details, {
    String note = '',
    CardFollowUp followUp = CardFollowUp.none,
    bool toPhone = false,
    bool force = false,
  }) async {
    if (state.status == CardReviewStatus.saving) return;
    final errors = CardValidator.validate(details);
    if (errors.isNotEmpty) {
      emit(CardReviewState(errors: errors));
      return;
    }
    if (!force) {
      BusinessCardEntity? existing;
      try {
        existing = await _findDuplicate(details);
      } catch (_) {
        // If the list cannot be read, save anyway rather than block the member.
      }
      if (existing != null) {
        emit(
          CardReviewState(
            status: CardReviewStatus.duplicate,
            existing: existing,
          ),
        );
        return;
      }
    }
    emit(const CardReviewState(status: CardReviewStatus.saving));
    try {
      final card = await _save(details, note: note, source: CardSource.scanned);
      emit(
        CardReviewState(
          status: CardReviewStatus.saved,
          saved: card,
          warning: await runCardAfterSave(
            details: details,
            note: note,
            followUp: followUp,
            toPhone: toPhone,
            followUpTask: _followUpTask,
            phoneSave: _phoneSave,
          ),
        ),
      );
    } catch (e, st) {
      emit(CardReviewState(error: AppErrorHandler.getDisplayMessage(e, st)));
    }
  }

  /// The member chose to replace the saved card. Its notes are kept: the old
  /// note goes after the new one.
  Future<void> replaceExisting(
    CardDetails details, {
    String note = '',
    CardFollowUp followUp = CardFollowUp.none,
    bool toPhone = false,
  }) async {
    final old = state.existing;
    if (old == null) return;
    emit(const CardReviewState(status: CardReviewStatus.saving));
    try {
      await _deleteSaved(old.id);
    } catch (e, st) {
      emit(CardReviewState(error: AppErrorHandler.getDisplayMessage(e, st)));
      return;
    }
    emit(const CardReviewState());
    await submit(
      details,
      note: mergeNotes(note, old.note),
      followUp: followUp,
      toPhone: toPhone,
      force: true,
    );
  }

  /// The member chose to cancel: the form stays as it was.
  void dismissDuplicate() => emit(const CardReviewState());

  static String mergeNotes(String fresh, String old) {
    final a = fresh.trim();
    final b = old.trim();
    if (b.isEmpty || a == b) return a;
    return a.isEmpty ? b : '$a\n$b';
  }
}
