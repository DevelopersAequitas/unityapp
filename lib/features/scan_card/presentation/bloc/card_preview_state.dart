import 'package:equatable/equatable.dart';
import '../../domain/entities/business_card_entity.dart';

enum CardPreviewStatus { loading, ready, saving, saved, failed, duplicate }

class CardPreviewState extends Equatable {
  final CardPreviewStatus status;
  final BusinessCardEntity? card;
  final String? error;

  /// The saved card this one repeats, while the member decides what to do.
  final BusinessCardEntity? existing;

  const CardPreviewState({
    this.status = CardPreviewStatus.loading,
    this.card,
    this.error,
    this.existing,
  });

  @override
  List<Object?> get props => [status, card, error, existing];
}
