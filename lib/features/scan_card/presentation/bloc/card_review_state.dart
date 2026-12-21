import 'package:equatable/equatable.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/scanned_card.dart';

enum CardReviewStatus { editing, saving, duplicate, saved }

class CardReviewState extends Equatable {
  final CardReviewStatus status;

  /// What is wrong with each field, until the member fixes it.
  final Map<CardField, String> errors;

  /// The saved card this one repeats, while the member decides what to do.
  final BusinessCardEntity? existing;
  final BusinessCardEntity? saved;

  /// The save failed. The details stay on screen so it can be tried again.
  final String? error;

  /// The contact was saved, but a follow-up step did not work.
  final String? warning;

  const CardReviewState({
    this.status = CardReviewStatus.editing,
    this.errors = const {},
    this.existing,
    this.saved,
    this.error,
    this.warning,
  });

  @override
  List<Object?> get props => [status, errors, existing, saved, error, warning];
}
