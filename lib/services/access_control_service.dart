import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';

import 'package:unity/services/app_config_service.dart';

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

  static const _membershipStartsAtKey = 'membership_starts_at';
  static const _membershipEndsAtKey = 'membership_ends_at';
  static const _trialStartsAtKey = 'trial_starts_at';
  static const _trialEndsAtKey = 'trial_ends_at';

  /// Starts as _unknownStatus so isFreePeer is true until we hear otherwise.
  static String _membershipStatus = _unknownStatus;
  static DateTime? _membershipStartsAt;
  static DateTime? _membershipEndsAt;
  static DateTime? _trialStartsAt;
  static DateTime? _trialEndsAt;

  /// Returns the cached membership status string (e.g. "free_peer", "member", etc.).
  /// Returns null when status has not been loaded yet.
  static String? get membershipStatus =>
      _membershipStatus == _unknownStatus ? null : _membershipStatus;

  /// Returns the cached membership expiry date (if any).
  static DateTime? get membershipEndsAt => _membershipEndsAt;

  /// Returns the cached membership start date (if any).
  static DateTime? get membershipStartsAt => _membershipStartsAt;

  /// Returns true if user has an active, unexpired free trial.
  static bool get isTrialActive {
    if (_trialEndsAt == null) return false;
    return _trialEndsAt!.isAfter(DateTime.now().toUtc());
  }

  /// Remaining days of trial (1..3, or 0 if expired/not active).
  static int get trialDaysRemaining {
    if (!isTrialActive || _trialEndsAt == null) return 0;
    final diff = _trialEndsAt!.difference(DateTime.now().toUtc());
    final inDays = diff.inDays;
    return inDays >= 0 ? inDays + 1 : 0;
  }

  static DateTime? get trialEndsAt => _trialEndsAt;
  static DateTime? get trialStartsAt => _trialStartsAt;

  /// Starts a free trial for [days] (default 3).
  static Future<void> startFreeTrial({int days = 3}) async {
    final now = DateTime.now().toUtc();
    _trialStartsAt = now;
    _trialEndsAt = now.add(Duration(days: days));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_trialStartsAtKey, _trialStartsAt!.toIso8601String());
    await prefs.setString(_trialEndsAtKey, _trialEndsAt!.toIso8601String());
  }

  /// Returns true if user has an active, unexpired Pro membership or active free trial.
  static bool get isPro {
    // If subscriptions / paywalls are disabled from backend app-config, unlock all features for free
    if (!AppConfigService.instance.isFeatureEnabled('subscriptions')) {
      return true;
    }

    // Active 3-day free trial grants Pro access
    if (isTrialActive) {
      return true;
    }

    // If we have an active, unexpired end date in the future, user is Pro regardless of string status variations
    if (_membershipEndsAt != null) {
      if (_membershipEndsAt!.isAfter(DateTime.now().toUtc())) {
        return true;
      }
    }
    if (_membershipStatus == _unknownStatus ||
        _membershipStatus == freePeerStatus ||
        _membershipStatus.toLowerCase() == 'free_peer' ||
        _membershipStatus.toLowerCase() == 'free' ||
        _membershipStatus.toLowerCase() == 'visitor' ||
        _membershipStatus.toLowerCase() == 'active') { // Account active status is not paid membership status
      return false;
    }
    return true;
  }

  /// Returns true if current user is a free user OR if status is not yet known OR if membership expired.
  static bool get isFreePeer => !isPro;

  /// Initialize membership status and expiry from API profile/auth response.
  /// Initialize membership status and expiry from API profile/auth or payment verification response.
  ///
  /// Pass the decoded JSON map that contains `membership_status` and dates.
  static Future<void> initFromProfile(Map<String, dynamic> profileData) async {
    final Map<String, dynamic> map = (profileData.containsKey('data') && profileData['data'] is Map)
        ? Map<String, dynamic>.from(profileData['data'] as Map)
        : profileData;

    final status = (map['membership_status'] ?? map['membershipStatus'])?.toString().trim();
    if (status != null && status.isNotEmpty) {
      _membershipStatus = status;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_membershipStatusKey, status);
    } else {
      if (_membershipEndsAt == null || _membershipEndsAt!.isBefore(DateTime.now().toUtc())) {
        _membershipStatus = freePeerStatus;
      }
    }

    final rawStartsAt = map['membership_starts_at'] ??
        map['membership_start_at'] ??
        map['membership_start_date'] ??
        map['membershipStartsAt'] ??
        map['membershipStartAt'];
    if (rawStartsAt != null) {
      final parsed = DateTime.tryParse(rawStartsAt.toString());
      if (parsed != null) {
        _membershipStartsAt = parsed.toUtc();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _membershipStartsAtKey,
          _membershipStartsAt!.toIso8601String(),
        );
      }
    }

    final rawEndsAt = map['membership_ends_at'] ??
        map['membership_end_at'] ??
        map['membership_end_date'] ??
        map['membership_expiry'] ??
        map['membership_expiry_date'] ??
        map['membershipEndsAt'] ??
        map['membershipExpiry'];
    if (rawEndsAt != null) {
      final parsed = DateTime.tryParse(rawEndsAt.toString());
      if (parsed != null) {
        _membershipEndsAt = parsed.toUtc();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _membershipEndsAtKey,
          _membershipEndsAt!.toIso8601String(),
        );
      }
    }
  }

  /// Load membership status and expiry from local storage (used on app restart before API).
  static Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final status = prefs.getString(_membershipStatusKey);
    if (status != null && status.trim().isNotEmpty) {
      _membershipStatus = status.trim();
    }
    final rawStartsAt = prefs.getString(_membershipStartsAtKey);
    if (rawStartsAt != null && rawStartsAt.trim().isNotEmpty) {
      _membershipStartsAt = DateTime.tryParse(rawStartsAt.trim())?.toUtc();
    }
    final rawEndsAt = prefs.getString(_membershipEndsAtKey);
    if (rawEndsAt != null && rawEndsAt.trim().isNotEmpty) {
      _membershipEndsAt = DateTime.tryParse(rawEndsAt.trim())?.toUtc();
    }
    final rawTrialStarts = prefs.getString(_trialStartsAtKey);
    if (rawTrialStarts != null && rawTrialStarts.trim().isNotEmpty) {
      _trialStartsAt = DateTime.tryParse(rawTrialStarts.trim())?.toUtc();
    }
    final rawTrialEnds = prefs.getString(_trialEndsAtKey);
    if (rawTrialEnds != null && rawTrialEnds.trim().isNotEmpty) {
      _trialEndsAt = DateTime.tryParse(rawTrialEnds.trim())?.toUtc();
    }
  }

  /// Clear cached / stored membership status (on logout).
  static Future<void> clear() async {
    _membershipStatus = _unknownStatus;
    _membershipStartsAt = null;
    _membershipEndsAt = null;
    _trialStartsAt = null;
    _trialEndsAt = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_membershipStatusKey);
    await prefs.remove(_membershipStartsAtKey);
    await prefs.remove(_membershipEndsAtKey);
    await prefs.remove(_trialStartsAtKey);
    await prefs.remove(_trialEndsAtKey);
  }

  /// Refresh membership status from `/profile` just-in-time before
  /// checking premium gates. Safe to call often; failures are ignored.
  static Future<void> refreshFromServerIfPossible() async {
    try {
      final api = ApiService();
      final response = await api.get('/profile', requiresAuth: true);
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
