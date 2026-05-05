import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';
import 'package:unity/features/leaderboard/domain/usecases/get_coin_history_usecase.dart';

// Events
abstract class CoinHistoryEvent {}
class FetchCoinHistory extends CoinHistoryEvent {}

// States
abstract class CoinHistoryState {}
class CoinHistoryInitial extends CoinHistoryState {}
class CoinHistoryLoading extends CoinHistoryState {}
class CoinHistoryLoaded extends CoinHistoryState {
  final List<CoinHistory> history;
  CoinHistoryLoaded(this.history);
}
class CoinHistoryError extends CoinHistoryState {
  final String message;
  CoinHistoryError(this.message);
}

// Bloc
class CoinHistoryBloc extends Bloc<CoinHistoryEvent, CoinHistoryState> {
  final GetCoinHistoryUseCase getCoinHistoryUseCase;

  CoinHistoryBloc({required this.getCoinHistoryUseCase}) : super(CoinHistoryInitial()) {
    on<FetchCoinHistory>((event, emit) async {
      emit(CoinHistoryLoading());
      try {
        final history = await getCoinHistoryUseCase();
        emit(CoinHistoryLoaded(history));
      } catch (e) {
        emit(CoinHistoryError(e.toString()));
      }
    });
  }
}
