import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/services/coin_service.dart';

/// CoinBloc - Business Logic Component for Coin System
/// 
/// Handles fetching and managing coins from the API.
class CoinBloc extends Bloc<CoinEvent, CoinState> {
  final CoinService _coinService = CoinService();
  int? _previousBalance;

  CoinBloc() : super(const CoinInitial()) {
    on<FetchCoinsEvent>(_onFetchCoins);
    on<RefreshCoinsEvent>(_onRefreshCoins);
  }

  /// Handles FetchCoinsEvent
  Future<void> _onFetchCoins(
    FetchCoinsEvent event,
    Emitter<CoinState> emit,
  ) async {
    emit(const CoinLoading());

    try {
      final result = await _coinService.fetchCoins();

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        int? deepSearch(Map m) {
          for (var key in m.keys) {
            final k = key.toString().toLowerCase();
            if (k.contains('coin') || k.contains('balance')) {
              if (m[key] is int) return m[key];
              if (int.tryParse(m[key]?.toString() ?? '') != null) return int.parse(m[key].toString());
            }
          }
          for (var val in m.values) {
            if (val is Map) {
              var res = deepSearch(val);
              if (res != null) return res;
            }
          }
          return null;
        }
        final userId = data['user_id']?.toString() ?? '';
        final coinsBalance = deepSearch(data) ?? 0;

        // Store previous balance for comparison
        final previous = _previousBalance;
        _previousBalance = coinsBalance;

        emit(CoinLoaded(
          userId: userId,
          coinsBalance: coinsBalance,
          previousBalance: previous,
        ));
      } else {
        emit(CoinError(result['message']?.toString() ?? 'Failed to fetch coins'));
      }
    } catch (e) {
      emit(CoinError('Error fetching coins: ${e.toString()}'));
    }
  }

  /// Handles RefreshCoinsEvent
  Future<void> _onRefreshCoins(
    RefreshCoinsEvent event,
    Emitter<CoinState> emit,
  ) async {
    // Keep previous balance from current state if loaded
    if (state is CoinLoaded) {
      final currentState = state as CoinLoaded;
      _previousBalance = currentState.coinsBalance;
    }

    try {
      final result = await _coinService.fetchCoins();

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        int? deepSearch(Map m) {
          for (var key in m.keys) {
            final k = key.toString().toLowerCase();
            if (k.contains('coin') || k.contains('balance')) {
              if (m[key] is int) return m[key];
              if (int.tryParse(m[key]?.toString() ?? '') != null) return int.parse(m[key].toString());
            }
          }
          for (var val in m.values) {
            if (val is Map) {
              var res = deepSearch(val);
              if (res != null) return res;
            }
          }
          return null;
        }
        final userId = data['user_id']?.toString() ?? '';
        final coinsBalance = deepSearch(data) ?? 0;

        // Use stored previous balance
        final previous = _previousBalance;
        _previousBalance = coinsBalance;

        emit(CoinLoaded(
          userId: userId,
          coinsBalance: coinsBalance,
          previousBalance: previous,
          isSilent: event.isSilent,
        ));
      } else {
        emit(CoinError(result['message']?.toString() ?? 'Failed to refresh coins'));
      }
    } catch (e) {
      emit(CoinError('Error refreshing coins: ${e.toString()}'));
    }
  }
}


