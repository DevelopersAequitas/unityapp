import '../entities/card_details.dart';
import '../entities/scanned_card.dart';

/// What must be right before a scanned card is saved: a name, and a way to
/// reach the person. Each problem is returned by field, with words the member
/// can act on.
class CardValidator {
  const CardValidator._();

  static final _email = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );

  static Map<CardField, String> validate(CardDetails d) {
    final errors = <CardField, String>{};
    final phone = d.phone.trim();
    final email = d.email.trim();
    if (d.name.trim().isEmpty) {
      errors[CardField.name] = 'Enter the person\'s name';
    }
    if (phone.isEmpty && email.isEmpty) {
      errors[CardField.phone] = 'Add a phone number or an email';
      errors[CardField.email] = 'Add a phone number or an email';
    }
    if (email.isNotEmpty && !_email.hasMatch(email)) {
      errors[CardField.email] = 'This email does not look right';
    }
    if (phone.isNotEmpty) {
      final digits = phone.replaceAll(RegExp(r'\D'), '').length;
      if (digits < 7 || digits > 15) {
        errors[CardField.phone] = 'This number does not look right';
      }
    }
    return errors;
  }
}
