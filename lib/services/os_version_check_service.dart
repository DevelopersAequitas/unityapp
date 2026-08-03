import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:unity/services/app_changelog_service.dart';

/// Result of the OS version check.
class OsCheckResult {
  /// True when the device OS is below the required minimum version.
  final bool needsOsUpdate;

  /// The minimum OS version required (e.g. "12", "15.0").
  final String? requiredVersion;

  /// The user's current OS version (e.g. "11", "14.8").
  final String? currentVersion;

  /// "Android" or "iOS"
  final String platform;

  const OsCheckResult({
    required this.needsOsUpdate,
    required this.platform,
    this.requiredVersion,
    this.currentVersion,
  });
}

/// OsVersionCheckService
///
/// Fetches the latest release from the backend and compares its
/// minimum OS version requirement against the device's actual OS.
///
/// Usage (in splash screen):
/// ```dart
/// final result = await OsVersionCheckService.check();
/// if (result.needsOsUpdate) {
///   // show blocking dialog
/// }
/// ```
class OsVersionCheckService {
  OsVersionCheckService._();

  /// Performs the full OS version check.
  ///
  /// Returns an [OsCheckResult] with `needsOsUpdate = false` on any error or
  /// when the backend has not enabled the check (`is_os_update_required = false`),
  /// so the app is never blocked by a network failure.
  static Future<OsCheckResult> check() async {
    final platform = Platform.isIOS ? 'iOS' : 'Android';

    try {
      // 1. Fetch the latest release from the backend
      final release = await AppChangelogService.fetchLatestRelease();

      if (release == null) {
        debugPrint('[OsVersionCheck] No release data — skipping check.');
        return OsCheckResult(needsOsUpdate: false, platform: platform);
      }

      // 2. If backend hasn't turned on the gate, skip
      if (!release.isOsUpdateRequired) {
        debugPrint('[OsVersionCheck] is_os_update_required = false — skipping.');
        return OsCheckResult(needsOsUpdate: false, platform: platform);
      }

      // 3. Get device OS version
      final deviceOsVersion = await _getDeviceOsVersion();
      if (deviceOsVersion == null) {
        debugPrint('[OsVersionCheck] Could not read device OS version — skipping.');
        return OsCheckResult(needsOsUpdate: false, platform: platform);
      }

      // 4. Compare
      if (Platform.isAndroid) {
        final minVersion = release.minAndroidVersion;
        if (minVersion == null || minVersion.isEmpty) {
          return OsCheckResult(needsOsUpdate: false, platform: platform);
        }
        final needsUpdate = _isVersionBelow(deviceOsVersion, minVersion);
        debugPrint(
          '[OsVersionCheck] Android: device=$deviceOsVersion, min=$minVersion, blocked=$needsUpdate',
        );
        return OsCheckResult(
          needsOsUpdate: needsUpdate,
          platform: platform,
          requiredVersion: minVersion,
          currentVersion: deviceOsVersion,
        );
      } else if (Platform.isIOS) {
        final minVersion = release.minIosVersion;
        if (minVersion == null || minVersion.isEmpty) {
          return OsCheckResult(needsOsUpdate: false, platform: platform);
        }
        final needsUpdate = _isVersionBelow(deviceOsVersion, minVersion);
        debugPrint(
          '[OsVersionCheck] iOS: device=$deviceOsVersion, min=$minVersion, blocked=$needsUpdate',
        );
        return OsCheckResult(
          needsOsUpdate: needsUpdate,
          platform: platform,
          requiredVersion: minVersion,
          currentVersion: deviceOsVersion,
        );
      }
    } catch (e) {
      debugPrint('[OsVersionCheck] Unexpected error: $e');
    }

    return OsCheckResult(needsOsUpdate: false, platform: platform);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Returns the device OS version as a string (e.g. "12", "15.1").
  static Future<String?> _getDeviceOsVersion() async {
    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await plugin.androidInfo;
        // release is the human-readable version like "12", "13"
        return info.version.release;
      } else if (Platform.isIOS) {
        final info = await plugin.iosInfo;
        return info.systemVersion;
      }
    } catch (e) {
      debugPrint('[OsVersionCheck] Error reading device info: $e');
    }
    return null;
  }

  /// Returns true if [deviceVersion] is strictly BELOW [minVersion].
  ///
  /// Compares each dot-separated segment as an integer.
  /// E.g. "11" < "12" → true
  ///       "15.0" < "15.1" → true
  ///       "16.0" < "15.0" → false
  static bool _isVersionBelow(String deviceVersion, String minVersion) {
    final deviceParts = deviceVersion.split('.').map(_toInt).toList();
    final minParts = minVersion.split('.').map(_toInt).toList();

    // Pad the shorter list with 0s so lengths match
    final length =
        deviceParts.length > minParts.length
            ? deviceParts.length
            : minParts.length;

    for (var i = 0; i < length; i++) {
      final d = i < deviceParts.length ? deviceParts[i] : 0;
      final m = i < minParts.length ? minParts[i] : 0;
      if (d < m) return true;
      if (d > m) return false;
    }
    // Versions are equal — not below
    return false;
  }

  static int _toInt(String s) => int.tryParse(s.trim()) ?? 0;
}
