import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/delete_my_card_usecase.dart';
import '../../domain/usecases/delete_saved_card_usecase.dart';
import '../../domain/usecases/update_saved_note_usecase.dart';

class CardActionState extends Equatable {
  final bool isBusy;

  /// True once the card is gone, so the screen can close.
  final bool deleted;

  /// A one-time message for the member. Every emission resets it.
  final String? message;
  final String? error;

  const CardActionState({
    this.isBusy = false,
    this.deleted = false,
    this.message,
    this.error,
  });

  @override
  List<Object?> get props => [isBusy, deleted, message, error];
}

/// Deleting a card and keeping a note on it, from the card's own screen.
class CardActionsCubit extends Cubit<CardActionState> {
  final DeleteMyCardUseCase _deleteMine;
  final DeleteSavedCardUseCase _deleteSaved;
  final UpdateSavedNoteUseCase _updateNote;

  CardActionsCubit({
    required DeleteMyCardUseCase deleteMine,
    required DeleteSavedCardUseCase deleteSaved,
    required UpdateSavedNoteUseCase updateNote,
  }) : _deleteMine = deleteMine,
       _deleteSaved = deleteSaved,
       _updateNote = updateNote,
       super(const CardActionState());

  Future<void> deleteMine(String id) => _run(() async {
    await _deleteMine(id);
    emit(const CardActionState(deleted: true));
  });

  Future<void> deleteSaved(String id) => _run(() async {
    await _deleteSaved(id);
    emit(const CardActionState(deleted: true));
  });

  Future<void> saveNote(String id, String note) => _run(() async {
    await _updateNote(id, note);
    emit(const CardActionState(message: 'Note saved'));
  });

  Future<void> _run(Future<void> Function() action) async {
    if (state.isBusy) return;
    emit(const CardActionState(isBusy: true));
    try {
      await action();
    } catch (e, st) {
      emit(CardActionState(error: AppErrorHandler.getDisplayMessage(e, st)));
    }
  }
}
