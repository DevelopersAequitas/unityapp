import 'package:equatable/equatable.dart';
import 'card_details.dart';

/// The fields of a card, used to say which ones need a second look.
enum CardField { name, jobTitle, company, phone, email, website, address }

/// What was read from a photo of a business card. It is a draft: the member
/// checks it before anything is saved.
class ScannedCard extends Equatable {
  final CardDetails details;

  /// Fields that were guessed from layout and wording, so the form should ask
  /// the member to look at them.
  final Set<CardField> check;

  /// More numbers and addresses found on the card, kept so none is lost.
  final List<String> otherPhones;
  final List<String> otherEmails;

  const ScannedCard({
    required this.details,
    this.check = const {},
    this.otherPhones = const [],
    this.otherEmails = const [],
  });

  static const empty = ScannedCard(details: CardDetails(name: ''));

  /// True when nothing useful was read.
  bool get isEmpty =>
      details.name.isEmpty &&
      details.phone.isEmpty &&
      details.email.isEmpty &&
      details.website.isEmpty &&
      details.company.isEmpty;

  @override
  List<Object?> get props => [details, check, otherPhones, otherEmails];
}
