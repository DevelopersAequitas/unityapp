import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:permission_handler/permission_handler.dart'
    hide PermissionStatus;

/// Result of a contact suitable for referral/forms: display name and primary phone.
class ContactPickResult {
  const ContactPickResult({required this.displayName, required this.phone});
  final String displayName;
  final String phone;
}

/// Service to request contacts permission and read device contacts (name + phone).
class ContactsService {
  /// Requests contacts permission. Returns true if granted (or already granted).
  static Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    if (status.isGranted || status.isLimited) return true;
    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }
    return false;
  }

  /// Checks if contacts permission is granted.
  static Future<bool> hasPermission() async {
    final status = await Permission.contacts.status;
    return status.isGranted || status.isLimited;
  }

  /// Uses flutter_contacts to request access (its own prompt on iOS/Android).
  /// Call this before getContacts() if you want the plugin's native prompt.
  static Future<bool> requestPermissionFlutterContacts() async {
    final status = await fc.FlutterContacts.permissions.request(fc.PermissionType.read);
    return status == fc.PermissionStatus.granted;
  }

  /// Fetches all contacts that have at least one phone number.
  /// Returns list of [ContactPickResult] with display name and first phone (normalized digits).
  static Future<List<ContactPickResult>> getContactsWithPhone() async {
    final status = await fc.FlutterContacts.permissions.request(fc.PermissionType.read);
    if (status != fc.PermissionStatus.granted) return [];

    final contacts = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.phone},
    );

    final List<ContactPickResult> results = [];
    for (final c in contacts) {
      if (c.phones.isEmpty) continue;
      final name = c.displayName!.trim();
      if (name.isEmpty) continue;
      final phone = _normalizePhone(c.phones.first.number);
      if (phone.isEmpty) continue;
      results.add(ContactPickResult(displayName: name, phone: phone));
    }
    results.sort((a, b) => a.displayName.compareTo(b.displayName));
    return results;
  }

  /// Keeps only digits; if longer than 10, takes last 10 (e.g. country code).
  static String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    return digits;
  }
}
