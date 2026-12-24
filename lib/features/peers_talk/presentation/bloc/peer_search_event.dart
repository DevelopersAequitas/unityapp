import 'package:equatable/equatable.dart';

sealed class PeerSearchEvent extends Equatable {
  const PeerSearchEvent();
  @override
  List<Object?> get props => [];
}

/// The user is typing: search after a short pause.
final class PeerSearchChanged extends PeerSearchEvent {
  const PeerSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

/// Search now.
final class PeerSearchSubmitted extends PeerSearchEvent {
  const PeerSearchSubmitted(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

final class PeerSearchCleared extends PeerSearchEvent {
  const PeerSearchCleared();
}
