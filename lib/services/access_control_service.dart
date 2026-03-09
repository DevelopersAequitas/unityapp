import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';

/// Centralized access control based on membership_status.
///
/// - Call [AccessControlService.initFromProfile] once after loading /auth/me or /profile
///   with the raw API map that contains `membership_status`.
/// - Use the getters (e.g. [isFreePeer]) in widgets / screens to decide what to show.
class AccessControlService {
  static const _membershipStatusKey = 'membership_status';
  static const String freePeerStatus = 'free_peer';

  /// Sentinel that means "not yet loaded from API or storage".
  static const String _unknownStatus = '_unknown_';

  /// Starts as _unknownStatus so isFreePeer is true until we hear otherwise.
  static String _membershipStatus = _unknownStatus;

  /// Returns the cached membership status string (e.g. "free_peer", "member", etc.).
  /// Returns null when status has not been loaded yet.
  static String? get membershipStatus =>
      _membershipStatus == _unknownStatus ? null : _membershipStatus;

  /// Returns true if current user is a free user OR if status is not yet known.
  /// Treating unknown as free (safe default) prevents premium bypass before
  /// the profile API has responded.
  static bool get isFreePeer =>
      _membershipStatus == _unknownStatus || _membershipStatus == freePeerStatus;

  /// Initialize membership status from API profile/auth response.
  ///
  /// Pass the decoded JSON map that contains `membership_status`.
  static Future<void> initFromProfile(Map<String, dynamic> profileData) async {
    final status = profileData['membership_status']?.toString().trim();
    if (status != null && status.isNotEmpty) {
      _membershipStatus = status;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_membershipStatusKey, status);
    }
  }

  /// Load membership status from local storage (used on app restart before API).
  static Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final status = prefs.getString(_membershipStatusKey);
    if (status != null && status.trim().isNotEmpty) {
      _membershipStatus = status.trim();
    }
  }

  /// Clear cached / stored membership status (on logout).
  static Future<void> clear() async {
    _membershipStatus = _unknownStatus;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_membershipStatusKey);
  }

  /// Refresh membership status from `/auth/me` just-in-time before
  /// checking premium gates. Safe to call often; failures are ignored.
  static Future<void> refreshFromServerIfPossible() async {
    try {
      final api = ApiService();
      final response = await api.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        Map<String, dynamic> userData;
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'];
          userData = data is Map<String, dynamic> ? data : decoded;
        } else {
          userData = <String, dynamic>{};
        }
        await initFromProfile(userData);
      }
    } catch (_) {
      // Network or auth error; keep existing membership_status.
    }
  }
}

