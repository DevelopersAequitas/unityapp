import '../../domain/entities/card_details.dart';

/// Builds a first draft of the member's own card from what Peers already knows
/// about them, so a new card needs only a check and an edit. Anything missing
/// is left empty, and nothing is made up.
class CardProfilePrefill {
  const CardProfilePrefill._();

  static CardDetails build({
    String? displayName,
    String? firstName,
    String? lastName,
    String? designation,
    String? company,
    String? phone,
    String? email,
    String? website,
    List<String?> addressParts = const [],
  }) {
    String clean(String? s) => (s ?? '').trim();
    final joined = '${clean(firstName)} ${clean(lastName)}'.trim();
    final name = clean(displayName).isNotEmpty ? clean(displayName) : joined;
    final address = addressParts.map(clean).where((s) => s.isNotEmpty).toList();
    return CardDetails(
      name: name,
      jobTitle: clean(designation),
      company: clean(company),
      phone: clean(phone),
      email: clean(email),
      website: clean(website),
      // The same place twice (a city repeated in the address) is written once.
      address: [
        for (var i = 0; i < address.length; i++)
          if (!address
              .take(i)
              .any((a) => a.toLowerCase() == address[i].toLowerCase()))
            address[i],
      ].join(', '),
    );
  }
}
