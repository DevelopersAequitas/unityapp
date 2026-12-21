import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/delete_saved_card_usecase.dart';
import '../../domain/usecases/get_saved_cards_usecase.dart';
import 'cards_state.dart';

export 'cards_state.dart';

/// Cards the member collected from other people, with search.
class SavedCardsCubit extends Cubit<CardsState> {
  final GetSavedCardsUseCase _get;
  final DeleteSavedCardUseCase _delete;
  Timer? _debounce;

  SavedCardsCubit({
    required GetSavedCardsUseCase getSavedCards,
    required DeleteSavedCardUseCase deleteSaved,
  }) : _get = getSavedCards,
       _delete = deleteSaved,
       super(const CardsState());

  Future<void> load({String? query}) async {
    final q = query ?? state.query;
    try {
      final cards = await _get(query: q);
      if (isClosed || q != state.query && query == null) return;
      emit(state.copyWith(status: CardsStatus.ready, cards: cards, query: q));
    } catch (e, st) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: CardsStatus.failed,
          query: q,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  /// Searches a moment after the member stops typing.
  void queryChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => load(query: text),
    );
  }

  Future<bool> delete(String id) async {
    try {
      await _delete(id);
      emit(
        state.copyWith(cards: state.cards.where((c) => c.id != id).toList()),
      );
      return true;
    } catch (e, st) {
      emit(state.copyWith(error: AppErrorHandler.getDisplayMessage(e, st)));
      return false;
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
