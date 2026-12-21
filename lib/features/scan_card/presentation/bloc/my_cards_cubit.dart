import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/delete_my_card_usecase.dart';
import '../../domain/usecases/get_my_cards_usecase.dart';
import 'cards_state.dart';

export 'cards_state.dart';

/// The member's own cards, the ones they give out.
class MyCardsCubit extends Cubit<CardsState> {
  final GetMyCardsUseCase _get;
  final DeleteMyCardUseCase _delete;

  MyCardsCubit({
    required GetMyCardsUseCase getMyCards,
    required DeleteMyCardUseCase deleteMyCard,
  }) : _get = getMyCards,
       _delete = deleteMyCard,
       super(const CardsState());

  Future<void> load() async {
    try {
      final cards = await _get();
      emit(state.copyWith(status: CardsStatus.ready, cards: cards));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: CardsStatus.failed,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  /// Returns true when the card was deleted.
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
}
