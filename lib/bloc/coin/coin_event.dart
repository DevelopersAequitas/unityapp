import 'package:equatable/equatable.dart';

/// CoinEvent - Events for CoinBloc
abstract class CoinEvent extends Equatable {
  const CoinEvent();

  @override
  List<Object?> get props => [];
}

/// FetchCoinsEvent - Fetches coins from API
class FetchCoinsEvent extends CoinEvent {
  const FetchCoinsEvent();
}

/// RefreshCoinsEvent - Refreshes coins from API
class RefreshCoinsEvent extends CoinEvent {
  const RefreshCoinsEvent();
}


