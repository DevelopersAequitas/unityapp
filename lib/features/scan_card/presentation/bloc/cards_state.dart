import 'package:equatable/equatable.dart';
import '../../domain/entities/business_card_entity.dart';

enum CardsStatus { loading, ready, failed }

/// A list of cards with the state of loading it. Used for both the member's
/// own cards and the cards saved from others.
class CardsState extends Equatable {
  final CardsStatus status;
  final List<BusinessCardEntity> cards;
  final String query;
  final String? error;

  const CardsState({
    this.status = CardsStatus.loading,
    this.cards = const [],
    this.query = '',
    this.error,
  });

  CardsState copyWith({
    CardsStatus? status,
    List<BusinessCardEntity>? cards,
    String? query,
    String? error,
  }) => CardsState(
    status: status ?? this.status,
    cards: cards ?? this.cards,
    query: query ?? this.query,
    error: error,
  );

  @override
  List<Object?> get props => [status, cards, query, error];
}
