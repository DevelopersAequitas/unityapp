import 'dart:convert';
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

  // TODO:
  static const int _cacheExpiryMinutes = 1; // Cache for 60 minutes

  // API endpoint for version checking (backend endpoint)
  static const String _versionCheckEndpoint = '/app/version';

  /// Get current app version from app metadata (Android/iOS)
  /// Uses package_info_plus to read the actual installed version
  static Future<String> getCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version; // e.g., "1.7.10"

      print('✅ Current app version from device: $version');
      return version;
    } catch (e) {
      print('❌ Error reading version from device: $e');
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
  static Future<VersionUpdateModel?> checkForUpdates() async {
    try {
      final apiService = ApiService();
      final currentVersion = await getCurrentVersion();

      print('Checking updates - Current Device Version: $currentVersion');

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
            print('Backend Version Info:');
            print('  Latest: ${modelWithVersion.latestVersion}');
            print('  Minimum Required: ${modelWithVersion.minVersion}');
            print('  Update Type: ${modelWithVersion.updateType}');
            print('  Current Installed: $currentVersion');
            print('  Force Update Required: ${modelWithVersion.isForceUpdateRequired}');

            return modelWithVersion;
          }
        } catch (e) {
          print('Error parsing version check response: $e');
        }
      } else {
        print('Version check failed with status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error checking for updates: $e');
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
      print('Error checking force update: $e');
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
      print('Error checking new features: $e');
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
      print('Error getting update info: $e');
    }
    return null;
  }

  /// --- CACHE HELPERS ---

  static Future<bool> _isCacheValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheckTime = prefs.getInt(_updateCheckCacheKey);

      // If cache doesn't exist, it's not valid
      if (lastCheckTime == null) {
        return false;
      }

      // Check if cache is still fresh (within last 60 minutes)
      final now = DateTime.now().millisecondsSinceEpoch;
      final cacheAge =
          (now - lastCheckTime) ~/ (1000 * 60); // Convert to minutes

      return cacheAge < _cacheExpiryMinutes;
    } catch (e) {
      print('Error checking cache validity: $e');
      return false;
    }
  }

  static Future<VersionUpdateModel?> _getCachedUpdate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString('${_updateCheckCacheKey}_data');

      if (cachedJson != null) {
        final json = jsonDecode(cachedJson);
        if (json != null && json is Map<String, dynamic>) {
          return VersionUpdateModel.fromJson(json);
        }
      }
    } catch (e) {
      print('Error reading cached update info: $e');
    }
    return null;
  }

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
      print('Error caching update info: $e');
    }
  }
}
