import 'package:equatable/equatable.dart';
import 'card_details.dart';

/// Where a card in the member's collection came from.
enum CardSource { mine, scanned, manual }

/// A business card: the member's own, or one saved from someone else.
class BusinessCardEntity extends Equatable {
  final String id;

  /// The short code that the card's web page and QR code are built on.
  final String slug;
  final CardDetails details;
  final CardSource source;

  /// The web address of the card page, as given by the server.
  final String shareUrl;
  final String note;
  final DateTime? savedAt;

  const BusinessCardEntity({
    required this.id,
    required this.slug,
    required this.details,
    required this.source,
    this.shareUrl = '',
    this.note = '',
    this.savedAt,
  });

  bool get isMine => source == CardSource.mine;

  @override
  List<Object?> get props => [
    id,
    slug,
    details,
    source,
    shareUrl,
    note,
    savedAt,
  ];
}
