import 'dart:io';

/// Model for version update information
///
/// Matches backend API response from: GET /api/v1/app/version or Admin App Updates Manager
class VersionUpdateModel {
  final String? minVersion; // Minimum version required for force update (critical_version)
  final String? latestVersion; // Latest available version
  final String? updateType; // "force", "optional", "mandatory", etc.
  final String? appStoreUrl; // iOS App Store URL
  final String? playStoreUrl; // Google Play Store URL
  final String? currentVersion; // Current installed app version (set at runtime)
  final bool isActive; // Whether update checking is enabled in backend admin panel
  final String? releaseNotes; // Release notes from backend

  VersionUpdateModel({
    this.minVersion,
    this.latestVersion,
    this.updateType,
    this.appStoreUrl,
    this.playStoreUrl,
    this.currentVersion,
    this.isActive = true,
    this.releaseNotes,
  });

  /// Factory constructor to create from API response JSON
  /// Handles both flat JSON and platform-nested configs ({android: {...}, ios: {...}})
  factory VersionUpdateModel.fromJson(Map<String, dynamic> rawJson) {
    Map<String, dynamic> json = rawJson;

    // 1. Check if response is wrapped under 'data'
    if (json['data'] is Map<String, dynamic>) {
      json = json['data'] as Map<String, dynamic>;
    }

    // 2. Check for platform-specific nested objects (Android vs iOS)
    if (Platform.isAndroid) {
      if (json['android'] is Map<String, dynamic>) {
        json = json['android'] as Map<String, dynamic>;
      } else if (json['android_config'] is Map<String, dynamic>) {
        json = json['android_config'] as Map<String, dynamic>;
      }
    } else if (Platform.isIOS) {
      if (json['ios'] is Map<String, dynamic>) {
        json = json['ios'] as Map<String, dynamic>;
      } else if (json['ios_config'] is Map<String, dynamic>) {
        json = json['ios_config'] as Map<String, dynamic>;
      }
    }

    // 3. Extract active flag (if false, update prompt is disabled by admin)
    bool activeFlag = true;
    if (json.containsKey('active')) {
      activeFlag = json['active'] == true || json['active'] == 1 || json['active'] == '1';
    } else if (json.containsKey('is_active')) {
      activeFlag = json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == '1';
    } else if (json.containsKey('status')) {
      activeFlag = json['status'] == true || json['status'] == 1 || json['status'] == '1' || json['status'] == 'active';
    }

    // 4. Extract critical/min version
    final minVer = (json['critical_version'] ??
            json['critical_version_forced'] ??
            json['min_version'] ??
            json['minVersion'] ??
            json['force_version'])
        ?.toString();

    // 5. Extract latest version
    final latestVer = (json['latest_version'] ??
            json['latestVersion'] ??
            json['version'] ??
            json['app_version'])
        ?.toString();

    // 6. Extract update level / type
    final updateLvl = (json['update_level'] ??
            json['update_type'] ??
            json['type'] ??
            json['level'])
        ?.toString();

    // 7. Extract Store URLs
    final appUrl = (json['app_store_url'] ??
            json['appstore_url'] ??
            json['ios_url'] ??
            json['store_url'])
        ?.toString();

    final playUrl = (json['play_store_url'] ??
            json['playstore_url'] ??
            json['android_url'] ??
            json['store_url'])
        ?.toString();

    // 8. Extract Release Notes
    final notes = (json['release_notes'] ??
            json['notes'] ??
            json['description'] ??
            json['whats_new'])
        ?.toString();

    return VersionUpdateModel(
      minVersion: minVer,
      latestVersion: latestVer,
      updateType: updateLvl,
      appStoreUrl: appUrl,
      playStoreUrl: playUrl,
      isActive: activeFlag,
      releaseNotes: notes,
    );
  }

  /// Convert to JSON for storage/API requests
  Map<String, dynamic> toJson() => {
    'min_version': minVersion,
    'latest_version': latestVersion,
    'update_type': updateType,
    'appstore_url': appStoreUrl,
    'playstore_url': playStoreUrl,
    'is_active': isActive,
    'release_notes': releaseNotes,
  };

  /// Check if force update is required
  /// Only true if active, AND (current < critical_version OR (update_type is force AND current < latest))
  bool get isForceUpdateRequired {
    if (!isActive) return false;
    if (currentVersion == null) return false;

    // 1. If current version is below the minimum/critical required version
    if (minVersion != null && minVersion!.isNotEmpty) {
      if (compareVersions(currentVersion!, minVersion!) < 0) {
        return true;
      }
    }

    // 2. Check if update_level is set to Force Update
    final isForceType = updateType != null &&
        (updateType!.toLowerCase().contains('force') ||
            updateType!.toLowerCase().contains('critical') ||
            updateType!.toLowerCase().contains('mandatory'));

    if (isForceType && latestVersion != null && latestVersion!.isNotEmpty) {
      return compareVersions(currentVersion!, latestVersion!) < 0;
    }

    return false;
  }

  /// Check if optional update is available
  /// Only true if active, NOT already force, AND current version < latest version
  bool get isOptionalUpdateAvailable {
    if (!isActive) return false;
    if (isForceUpdateRequired) return false;
    if (currentVersion == null || latestVersion == null || latestVersion!.isEmpty) {
      return false;
    }

    // Only available if installed version is strictly less than latest version
    return compareVersions(currentVersion!, latestVersion!) < 0;
  }

  /// Compare two version strings (e.g., "1.2.3")
  /// Returns:
  ///   -1 if version1 < version2
  ///    0 if version1 == version2
  ///    1 if version1 > version2
  static int compareVersions(String version1, String version2) {
    final v1Parts = version1.split('.').map((e) {
      final cleanPart = e.split('+')[0].replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleanPart) ?? 0;
    }).toList();

    final v2Parts = version2.split('.').map((e) {
      final cleanPart = e.split('+')[0].replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleanPart) ?? 0;
    }).toList();

    final maxLength = v1Parts.length > v2Parts.length
        ? v1Parts.length
        : v2Parts.length;
    while (v1Parts.length < maxLength) {
      v1Parts.add(0);
    }
    while (v2Parts.length < maxLength) {
      v2Parts.add(0);
    }

    for (int i = 0; i < maxLength; i++) {
      if (v1Parts[i] < v2Parts[i]) return -1;
      if (v1Parts[i] > v2Parts[i]) return 1;
    }
    return 0;
  }

  /// Check if force update is required (current version < minimum version)
  static bool shouldForceUpdate(
    String currentVersion,
    String minimumRequiredVersion,
  ) {
    return compareVersions(currentVersion, minimumRequiredVersion) < 0;
  }

  /// Check if new update is available (current version < latest version)
  static bool isUpdateAvailable(String currentVersion, String latestVersion) {
    return compareVersions(currentVersion, latestVersion) < 0;
  }
}
