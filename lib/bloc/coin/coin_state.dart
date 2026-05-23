import 'package:equatable/equatable.dart';

/// CoinState - States for CoinBloc
abstract class CoinState extends Equatable {
  const CoinState();

  @override
  List<Object?> get props => [];
}

/// CoinInitial - Initial state
class CoinInitial extends CoinState {
  const CoinInitial();
}

/// CoinLoading - Loading state
class CoinLoading extends CoinState {
  const CoinLoading();
}

/// CoinLoaded - Successfully loaded coins
class CoinLoaded extends CoinState {
  final String userId;
  final int coinsBalance;
  final int? previousBalance; // To detect increases
  final bool isSilent;

  const CoinLoaded({
    required this.userId,
    required this.coinsBalance,
    this.previousBalance,
    this.isSilent = false,
  });

  @override
  List<Object?> get props => [userId, coinsBalance, previousBalance, isSilent];

  /// Check if coins increased
  bool get hasIncreased => !isSilent && previousBalance != null && coinsBalance > previousBalance!;

  /// Get the increase amount
  int? get increaseAmount => hasIncreased ? coinsBalance - previousBalance! : null;
}

/// CoinError - Error state
class CoinError extends CoinState {
  final String message;

  const CoinError(this.message);

  @override
  List<Object?> get props => [message];
}


