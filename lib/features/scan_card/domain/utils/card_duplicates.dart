import '../entities/business_card_entity.dart';
import '../entities/card_details.dart';

/// Finds a card the member already saved. It is a best guess, not a promise:
/// the same email, the same phone number, the same card code, or the same
/// name at the same company. Anything else is treated as a different person.
class CardDuplicates {
  const CardDuplicates._();

  static BusinessCardEntity? find(
    CardDetails d,
    List<BusinessCardEntity> saved, {
    String slug = '',
  }) {
    for (final e in saved) {
      if (_same(d, e, slug)) return e;
    }
    return null;
  }

  static bool _same(CardDetails d, BusinessCardEntity e, String slug) {
    final o = e.details;
    if (slug.isNotEmpty && e.slug == slug) return true;
    if (_text(d.email).isNotEmpty && _text(d.email) == _text(o.email)) {
      return true;
    }
    final phone = _phone(d.phone);
    if (phone.isNotEmpty && phone == _phone(o.phone)) return true;
    return _text(d.name).isNotEmpty &&
        _text(d.name) == _text(o.name) &&
        _text(d.company) == _text(o.company);
  }

  static String _text(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// The last ten digits, so +91 98765 43210 and 098765-43210 match. Short
  /// numbers are ignored, as they are too easy to share by chance.
  static String _phone(String s) {
    final digits = s.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) return '';
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }
}
