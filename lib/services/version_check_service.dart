import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:unity/models/version_update_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// VersionCheckService - Checks for force updates and new features
///
/// This service:
/// 1. Fetches the current app version from pubspec.yaml
/// 2. Calls the backend API endpoint: GET /api/v1/app/version
/// 3. Compares versions to determine update requirements
/// 4. Caches update check to avoid excessive API calls
class VersionCheckService {
  static const String _updateCheckCacheKey = 'last_version_check';

  // API endpoint for version checking (backend endpoint)
  static const String _versionCheckEndpoint = '/app/version';

  static VersionUpdateModel? _cachedUpdateModel;

  /// Get current app version from app metadata (Android/iOS)
  /// Uses package_info_plus to read the actual installed version
  static Future<String> getCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version; // e.g., "1.7.10"

      debugPrint('✅ Current app version from device: $version');
      return version;
    } catch (e) {
      debugPrint('❌ Error reading version from device: $e');
      return '1.0.0'; // Fallback version
    }
  }

  /// Check for updates from backend API
  ///
  /// Calls backend endpoint: GET /api/v1/app/version
  /// Response includes:
  /// - latest_version: Latest available version
  /// - min_version: Minimum required version
  /// - update_type: "force" or "optional"
  /// - playstore_url: Google Play Store link
  /// - appstore_url: iOS App Store link
  static Future<VersionUpdateModel?> checkForUpdates({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedUpdateModel != null) {
      return _cachedUpdateModel;
    }
    try {
      final apiService = ApiService();
      final currentVersion = await getCurrentVersion();

      debugPrint('Checking updates - Current Device Version: $currentVersion');

      // Call backend API endpoint (auth not required for version check)
      final response = await apiService.get(
        _versionCheckEndpoint,
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        try {
          final jsonResponse = jsonDecode(response.body);

          // Backend returns { "status": true, "data": {...} }
          if (jsonResponse['status'] == true && jsonResponse['data'] != null) {
            final data = jsonResponse['data'] as Map<String, dynamic>;
            final updateModel = VersionUpdateModel.fromJson(data);

            // Inject current version so the model can compare directly
            final modelWithVersion = VersionUpdateModel(
              minVersion: updateModel.minVersion,
              latestVersion: updateModel.latestVersion,
              updateType: updateModel.updateType,
              appStoreUrl: updateModel.appStoreUrl,
              playStoreUrl: updateModel.playStoreUrl,
              currentVersion: currentVersion,
            );

            // Log version comparison for debugging
            debugPrint('Backend Version Info:');
            debugPrint('  Latest: ${modelWithVersion.latestVersion}');
            debugPrint('  Minimum Required: ${modelWithVersion.minVersion}');
            debugPrint('  Update Type: ${modelWithVersion.updateType}');
            debugPrint('  Current Installed: $currentVersion');
            debugPrint('  Force Update Required: ${modelWithVersion.isForceUpdateRequired}');

            _cachedUpdateModel = modelWithVersion;
            return modelWithVersion;
          }
        } catch (e) {
          debugPrint('Error parsing version check response: $e');
        }
      } else {
        debugPrint('Version check failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error checking for updates: $e');
    }

    return null;
  }

  /// Check if force update is required
  ///
  /// Returns true if update_type = "force" from backend
  static Future<bool> isForceUpdateRequired() async {
    try {
      // Check cache first
      // if (await _isCacheValid()) {
      //   final cached = await _getCachedUpdate();
      //   if (cached != null) {
      //     return cached.isForceUpdateRequired;
      //   }
      // }

      final updateInfo = await checkForUpdates();
      if (updateInfo != null) {
        // Cache the result
        await _cacheUpdateInfo(updateInfo);
        return updateInfo.isForceUpdateRequired;
      }
    } catch (e) {
      debugPrint('Error checking force update: $e');
    }
    return false;
  }

  /// Check if new optional update is available
  ///
  /// Returns true if update_type = "optional" from backend
  static Future<bool> hasNewFeatures() async {
    try {
      // Check cache first
      // if (await _isCacheValid()) {
      //   final cached = await _getCachedUpdate();
      //   if (cached != null) {
      //     return cached.isOptionalUpdateAvailable;
      //   }
      // }

      final updateInfo = await checkForUpdates();
      if (updateInfo != null) {
        // Cache the result
        await _cacheUpdateInfo(updateInfo);
        return updateInfo.isOptionalUpdateAvailable;
      }
    } catch (e) {
      debugPrint('Error checking new features: $e');
    }
    return false;
  }

  /// Get full update information (for displaying specific messages)
  static Future<VersionUpdateModel?> getUpdateInfo() async {
    try {
      // Check cache first
      // if (await _isCacheValid()) {
      //   final cached = await _getCachedUpdate();
      //   if (cached != null) {
      //     return cached;
      //   }
      // }

      final updateInfo = await checkForUpdates();
      if (updateInfo != null) {
        await _cacheUpdateInfo(updateInfo);
        return updateInfo;
      }
    } catch (e) {
      debugPrint('Error getting update info: $e');
    }
    return null;
  }

  /// --- CACHE HELPERS ---

  static Future<void> _cacheUpdateInfo(VersionUpdateModel updateInfo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;

      await prefs.setInt(_updateCheckCacheKey, now);
      await prefs.setString(
        '${_updateCheckCacheKey}_data',
        jsonEncode(updateInfo.toJson()),
      );
    } catch (e) {
      debugPrint('Error caching update info: $e');
    }
  }
}
