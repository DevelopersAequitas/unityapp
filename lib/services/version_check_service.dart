import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:unity/models/version_update_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// VersionCheckService - Checks for force updates and new features
///
/// This service:
/// 1. Fetches the current app version from package metadata
/// 2. Calls the backend API endpoint: GET /api/v1/app/version
/// 3. Compares versions to determine update requirements
/// 4. Caches update check to avoid excessive API calls
class VersionCheckService {
  static const String _updateCheckCacheKey = 'last_version_check';

  // API endpoint for version checking (backend endpoint)
  static const String _versionCheckEndpoint = '/app/version';

  static VersionUpdateModel? _cachedUpdateModel;

  /// Get current app version from app metadata (Android/iOS)
  static Future<String> getCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version; // e.g., "1.8.7"

      debugPrint('✅ Current app version from device: $version');
      return version;
    } catch (e) {
      debugPrint('❌ Error reading version from device: $e');
      return '1.0.0'; // Fallback version
    }
  }

  /// Check for updates from backend API
  static Future<VersionUpdateModel?> checkForUpdates({
    bool forceRefresh = false,
  }) async {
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
          debugPrint('[VersionCheckService] Raw server response body: ${response.body}');
          final jsonResponse = jsonDecode(response.body);
          Map<String, dynamic>? data;
          if (jsonResponse is Map<String, dynamic>) {
            if (jsonResponse['data'] is Map<String, dynamic>) {
              data = jsonResponse['data'] as Map<String, dynamic>;
            } else {
              data = jsonResponse;
            }
          }

          if (data != null) {
            final updateModel = VersionUpdateModel.fromJson(data);

            // Inject current version so the model can compare directly
            final modelWithVersion = VersionUpdateModel(
              minVersion: updateModel.minVersion,
              latestVersion: updateModel.latestVersion,
              updateType: updateModel.updateType,
              appStoreUrl: updateModel.appStoreUrl,
              playStoreUrl: updateModel.playStoreUrl,
              currentVersion: currentVersion,
              isActive: updateModel.isActive,
              releaseNotes: updateModel.releaseNotes,
            );

            // Log version comparison for debugging
            debugPrint('Backend Version Info:');
            debugPrint('  Active Flag: ${modelWithVersion.isActive}');
            debugPrint('  Latest: ${modelWithVersion.latestVersion}');
            debugPrint('  Minimum Required: ${modelWithVersion.minVersion}');
            debugPrint('  Update Type: ${modelWithVersion.updateType}');
            debugPrint('  Current Installed: $currentVersion');
            debugPrint('  Force Update Required: ${modelWithVersion.isForceUpdateRequired}');
            debugPrint('  Optional Update Available: ${modelWithVersion.isOptionalUpdateAvailable}');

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
