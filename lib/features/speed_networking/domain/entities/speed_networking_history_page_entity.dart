import 'package:equatable/equatable.dart';

/// All-time totals across every past session of the current user.
/// Supplied by the backend so the app never sums page-by-page.
class SpeedNetworkingHistoryTotalsEntity extends Equatable {
  final int sessionsCount;
  final int peersMet;
  final int livesImpacted;
  final int coinsEarned;

  const SpeedNetworkingHistoryTotalsEntity({
    required this.sessionsCount,
    required this.peersMet,
    required this.livesImpacted,
    required this.coinsEarned,
  });

  @override
  List<Object?> get props => [
    sessionsCount,
    peersMet,
    livesImpacted,
    coinsEarned,
  ];
}

/// One page of the user's Speed Collaboration history.
///
/// [items] stay raw maps for now because the history screen and the local
/// history cache already speak that shape.
class SpeedNetworkingHistoryPageEntity extends Equatable {
  final List<Map<String, dynamic>> items;
  final int page;
  final bool hasMore;
  final SpeedNetworkingHistoryTotalsEntity? totals;

  const SpeedNetworkingHistoryPageEntity({
    required this.items,
    required this.page,
    required this.hasMore,
    this.totals,
  });

  @override
  List<Object?> get props => [items, page, hasMore, totals];
}
