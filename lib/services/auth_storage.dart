import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/database_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';

/// AuthStorage - Manages authentication tokens with persistence across app updates
///
/// Uses DUAL storage for maximum reliability:
/// 1. flutter_secure_storage (primary) - Uses Keychain (iOS) / Keystore (Android)
///    - Persists across app updates
///    - Encrypted storage for sensitive data
/// 2. SharedPreferences (fallback) - Backup for migration and compatibility
///
/// When new app version is installed, tokens are preserved from both storages.
class AuthStorage {
  static const String _tokenKey = 'auth_token';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userPhoneKey = 'user_phone';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(), // Fixes Android Keystore random wipe/logout issues
  );

  /// Saves the user email to SharedPreferences
  Future<void> saveUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userEmailKey, email.trim().toLowerCase());
  }

  /// Retrieves the saved user email
  Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  /// Saves the user phone to SharedPreferences
  Future<void> saveUserPhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPhoneKey, phone.trim());
  }

  /// Retrieves the saved user phone
  Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userPhoneKey);
  }

  static const String _pendingApprovalKey = 'pending_approval_status';

  /// Saves whether the account is currently pending admin approval
  Future<void> setPendingApproval(bool isPending) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pendingApprovalKey, isPending);
  }

  /// Checks if the account is currently marked as pending admin approval
  Future<bool> isPendingApproval() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_pendingApprovalKey) ?? false;
  }

  /// Clears pending approval state
  Future<void> clearPendingApproval() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingApprovalKey);
  }

  /// Saves the user ID to SharedPreferences
  Future<void> saveUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
  }

  /// Retrieves the saved user ID
  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  /// Saves the authentication token to BOTH secure storage and SharedPreferences
  /// Ensures token survives app updates and provides redundancy
  Future<void> saveToken(String token) async {
    final trimmedToken = token.trim();
    if (trimmedToken.isEmpty) {
      throw Exception('Cannot save empty token');
    }

    // Save to secure storage (primary - persists across updates)
    await _secureStorage.write(key: _tokenKey, value: trimmedToken);

    // Also save to SharedPreferences (backup + for Android backup/restore)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, trimmedToken);
    await prefs.setBool(_isLoggedInKey, true);
    await prefs.reload();

    // Verify at least one save succeeded
    final fromSecure = await _secureStorage.read(key: _tokenKey);
    final fromPrefs = prefs.getString(_tokenKey);
    if ((fromSecure == null || fromSecure.isEmpty) &&
        (fromPrefs == null || fromPrefs.isEmpty)) {
      throw Exception('Token verification failed: could not verify save');
    }
    debugPrint('🔑 [AuthStorage] Saved Bearer Token: $trimmedToken');
  }

  /// Retrieves token - tries secure storage first, then SharedPreferences
  /// Migrates from SharedPreferences to secure storage if found there (old installs)
  Future<String?> getToken() async {
    try {
      // 1. Try secure storage first (primary)
      var token = await _secureStorage.read(key: _tokenKey);
      if (token != null && token.trim().isNotEmpty) {
        return token.trim();
      }

      // 2. Fallback: check SharedPreferences (migration from old version)
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      token = prefs.getString(_tokenKey);
      if (token != null && token.trim().isNotEmpty) {
        // Migrate to secure storage for future reads
        await _secureStorage.write(key: _tokenKey, value: token.trim());
        return token.trim();
      }
      return null;
    } catch (_) {
      // Fallback to SharedPreferences on any secure storage error
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload();
        final token = prefs.getString(_tokenKey);
        if (token != null && token.trim().isNotEmpty) {
          return token.trim();
        }
      } catch (_) {}
      return null;
    }
  }

  /// Clears token from BOTH storages completely
  Future<void> clearToken() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
      await _secureStorage.deleteAll();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove('locally_followed_ids');
    await prefs.remove('locally_unfollowed_ids');
    await prefs.remove('referral_code');
    await prefs.remove('cached_my_connections');
    await prefs.remove('cached_connection_requests');
    await prefs.remove('cached_chats');
    await prefs.remove('current_user_id');
    await prefs.remove('current_user_display_name');
    await prefs.remove('current_user_avatar_url');
    await prefs.remove('current_user_profile');
    await prefs.remove('locally_bookmarked_peers_data');
    await prefs.remove(_completedPostApprovalOfferKey);
    await prefs.setBool(_isLoggedInKey, false);
    await prefs.reload();
    
    // Clear the local SQLite cache to ensure no stale data across logins
    try {
      await DatabaseService.instance.clear();
    } catch (_) {}

    // Invalidate and delete FCM token on logout to prevent old user notifications
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}

    // Clear in-memory caches to prevent old user data leaks
    try {
      MembersCacheService.instance.clear();
      ProfileRemoteDataSourceImpl.clearCache();
    } catch (_) {}
  }

  static const String _completedPostApprovalOfferKey = 'completed_post_approval_offer';

  /// Saves whether user has finished the post-approval plan offer / free trial selection
  Future<void> setCompletedPostApprovalOffer(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completedPostApprovalOfferKey, completed);
  }

  /// Checks if user has already completed post-approval plan offer / free trial selection
  Future<bool> hasCompletedPostApprovalOffer() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completedPostApprovalOfferKey) ?? false;
  }

  /// Checks if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
