import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:permission_handler/permission_handler.dart'
    hide PermissionStatus;
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';

/// Result of a contact suitable for referral/forms: display name, primary phone, optional email and address.
class ContactPickResult {
  const ContactPickResult({
    required this.displayName,
    required this.phone,
    this.email,
    this.address,
  });
  final String displayName;
  final String phone;
  final String? email;
  final String? address;
}

/// Service to request contacts permission and read device contacts (name + phone).
class ContactsService {
  /// Flag to control whether contact data should actually be uploaded to the server in debug mode.
  /// When set to false, permission is still requested, but the contact list is not read or uploaded.
  static const bool _kUploadContactsInDebug = false;

  /// Requests contacts permission. Returns true if granted (or already granted).
  static Future<bool> requestPermission({bool openSettingsIfDenied = true}) async {
    final status = await Permission.contacts.request();
    if (status.isGranted || status.isLimited) {
      unawaited(uploadContacts(force: true));
      return true;
    }
    if (status.isPermanentlyDenied && openSettingsIfDenied) {
      await openAppSettings();
      return false;
    }
    return false;
  }

  /// Checks if contacts permission is granted.
  static Future<bool> hasPermission() async {
    final status = await Permission.contacts.status;
    if (status.isGranted || status.isLimited) return true;
    try {
      final fcStatus = await fc.FlutterContacts.permissions.check(
        fc.PermissionType.read,
      );
      return fcStatus == fc.PermissionStatus.granted;
    } catch (_) {
      return false;
    }
  }

  /// Uses flutter_contacts to request access (its own prompt on iOS/Android).
  /// Call this before getContacts() if you want the plugin's native prompt.
  static Future<bool> requestPermissionFlutterContacts() async {
    final status = await fc.FlutterContacts.permissions.request(
      fc.PermissionType.read,
    );
    final granted = status == fc.PermissionStatus.granted;
    if (granted) {
      unawaited(uploadContacts(force: true));
    }
    return granted;
  }

  /// Reads all contacts from device and uploads them to the contactPosts API.
  static Future<void> uploadContacts({bool force = false}) async {
    if (kDebugMode && !_kUploadContactsInDebug) {
      debugPrint('[ContactsService] Skipping contacts upload in debug mode (permission ask only).');
      return;
    }
    debugPrint('[ContactsService] uploadContacts called.');
    try {
      final token = await ApiService().getToken();
      debugPrint(
        '[ContactsService] Token retrieved. Has token: ${token != null && token.isNotEmpty}',
      );
      if (token == null || token.isEmpty) {
        debugPrint(
          '[ContactsService] User is not logged in. Skipping contact upload.',
        );
        return;
      }

      // Check contacts upload status from backend to avoid duplicate uploads
      try {
        debugPrint('[ContactsService] Checking contact permission status from API...');
        final statusResponse = await ApiService().get(
          ApiEndpoints.contactsPermission,
          requiresAuth: true,
        );
        if (statusResponse.statusCode == 200) {
          final data = jsonDecode(statusResponse.body);
          bool isAlreadyUploaded = false;
          if (data is Map<String, dynamic>) {
            final success = data['success'] ?? true;
            if (success) {
              final nestedData = data['data'];
              if (nestedData is Map<String, dynamic>) {
                if (nestedData['contacts_allowed'] == true) {
                  isAlreadyUploaded = true;
                }
              }
            }
          }
          if (isAlreadyUploaded) {
            debugPrint('[ContactsService] Contacts already uploaded/permission verified according to API. Skipping upload.');
            return;
          }
        }
      } catch (e) {
        debugPrint('[ContactsService] Error checking contacts status: $e');
        // Proceeding in case checking failed to ensure contacts can still be synced
      }

      final hasPerm = await hasPermission();
      if (!hasPerm) {
        debugPrint(
          '[ContactsService] Contact permission not granted. Skipping upload.',
        );
        return;
      }

      final rawContacts = await fc.FlutterContacts.getAll(
        properties: {
          fc.ContactProperty.name,
          fc.ContactProperty.phone,
          fc.ContactProperty.email,
          fc.ContactProperty.address,
          fc.ContactProperty.organization,
          fc.ContactProperty.note,
          
        },
      );

      final List<fc.Contact> contacts = [];
      int noPhonesCount = 0;
      int emptyNameCount = 0;
      int emptyNormalizedPhoneCount = 0;

      for (final c in rawContacts) {
        if (c.phones.isEmpty) {
          noPhonesCount++;
          continue;
        }
        final name = (c.displayName ?? '').trim();
        if (name.isEmpty) {
          emptyNameCount++;
          continue;
        }
        final phone = _normalizePhone(c.phones.first.number);
        if (phone.isEmpty) {
          emptyNormalizedPhoneCount++;
          continue;
        }
        contacts.add(c);
      }

      debugPrint(
        '[ContactsService] Raw contacts count: ${rawContacts.length}. '
        'Valid for upload: ${contacts.length}. '
        'Skipped (no phone: $noPhonesCount, empty name: $emptyNameCount, empty normalized phone: $emptyNormalizedPhoneCount).',
      );

      if (contacts.isEmpty) {
        debugPrint(
          '[ContactsService] No contacts with valid phone numbers found to upload.',
        );
        return;
      }

      debugPrint(
        '[ContactsService] Uploading ${contacts.length} detailed contacts in batches...',
      );

      int successCount = 0;
      const int batchSize = 15;
      bool abort = false;

      for (int i = 0; i < contacts.length && !abort; i += batchSize) {
        final end = (i + batchSize < contacts.length)
            ? i + batchSize
            : contacts.length;
        final batch = contacts.sublist(i, end);

        await Future.wait(
          batch.map((c) async {
            if (abort) return;
            final name = (c.displayName ?? '').trim();
            final phone = _normalizePhone(c.phones.first.number);
            debugPrint('[ContactsService] Uploading contact: "$name" ($phone)...');
            try {
              final response = await ApiService().post(
                ApiEndpoints.contactPosts,
                body: {
                  'full_name': name,
                  'phone': phone,
                  'first_name': c.name?.first,
                  'last_name': c.name?.last,
                  'middle_name': c.name?.middle,
                  'nickname': c.name?.nickname,
                  'email': c.emails.isNotEmpty ? c.emails.first.address : null,
                  'company': c.organizations.isNotEmpty
                      ? c.organizations.first.name
                      : null,
                  'job_title': c.organizations.isNotEmpty
                      ? c.organizations.first.jobTitle
                      : null,
                  'notes': c.notes.isNotEmpty ? c.notes.first.note : null,
                  'emails': c.emails.map((e) => e.address).toList(),
                  'phones': c.phones
                      .map((p) => _normalizePhone(p.number))
                      .toList(),
                  'addresses': c.addresses
                      .map(
                        (a) => {
                          'street': a.street,
                          'city': a.city,
                          'state': a.state,
                          'postalCode': a.postalCode,
                          'country': a.country,
                        },
                      )
                      .toList(),
                },
                requiresAuth: true,
              );

              if (response.statusCode == 200 || response.statusCode == 201) {
                successCount++;
                debugPrint('[ContactsService] Successfully uploaded: "$name"');
              } else if (response.statusCode == 401 ||
                  response.statusCode == 403) {
                debugPrint(
                  '[ContactsService] Auth error ${response.statusCode} during upload of "$name". Aborting.',
                );
                abort = true;
              } else {
                debugPrint(
                  '[ContactsService] Failed to upload contact "$name": ${response.statusCode} - ${response.body}',
                );
              }
            } catch (e) {
              debugPrint(
                '[ContactsService] Error uploading contact "$name": $e',
              );
            }
          }),
        );
      }

      debugPrint(
        '[ContactsService] Contact upload complete. Successfully uploaded $successCount of ${contacts.length} detailed contacts.',
      );
    } catch (e) {
      debugPrint('[ContactsService] Error uploading contacts: $e');
    }
  }

  /// Fetches all contacts that have at least one phone number.
  /// Returns list of [ContactPickResult] with display name, first phone (normalized digits),
  /// and optionally email and address if available.
  static Future<List<ContactPickResult>> getContactsWithPhone() async {
    bool hasPerm = await hasPermission();
    if (!hasPerm) {
      final status = await fc.FlutterContacts.permissions.request(
        fc.PermissionType.read,
      );
      if (status != fc.PermissionStatus.granted) return [];
    }

    final contacts = await fc.FlutterContacts.getAll(
      properties: {
        fc.ContactProperty.name,
        fc.ContactProperty.phone,
        fc.ContactProperty.email,
        fc.ContactProperty.address,
      },
    );

    final List<ContactPickResult> results = [];
    for (final c in contacts) {
      if (c.phones.isEmpty) continue;

      String name = (c.displayName ?? '').trim();
      if (name.isEmpty) {
        final first = c.name?.first ?? '';
        final last = c.name?.last ?? '';
        name = '$first $last'.trim();
      }
      if (name.isEmpty) continue;

      final phone = _normalizePhone(c.phones.first.number);
      if (phone.isEmpty) continue;

      // Optional: pick first email if available
      final email =
          (c.emails.isNotEmpty) ? c.emails.first.address.trim() : null;

      // Optional: build first address string if available
      String? address;
      if (c.addresses.isNotEmpty) {
        final a = c.addresses.first;
        final parts = [
          a.street,
          a.city,
          a.state,
          a.postalCode,
          a.country,
        ]
            .where((s) => s != null && s.trim().isNotEmpty)
            .map((s) => s!.trim())
            .toList();
        if (parts.isNotEmpty) address = parts.join(', ');
      }

      results.add(ContactPickResult(
        displayName: name,
        phone: phone,
        email: email?.isEmpty == true ? null : email,
        address: address,
      ));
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
