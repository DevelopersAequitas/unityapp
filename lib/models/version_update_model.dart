/// Model for version update information
///
/// Matches backend API response from: GET /api/v1/app/version
class VersionUpdateModel {
  final String? minVersion; // Minimum version required for force update
  final String? latestVersion; // Latest available version
  final String? updateType; // "force", "optional", etc.
  final String? appStoreUrl; // iOS App Store URL
  final String? playStoreUrl; // Google Play Store URL
  final String?
  currentVersion; // Current installed app version (set at runtime)

  VersionUpdateModel({
    this.minVersion,
    this.latestVersion,
    this.updateType,
    this.appStoreUrl,
    this.playStoreUrl,
    this.currentVersion,
  });

  /// Factory constructor to create from API response JSON
  /// Expects response format from backend
  factory VersionUpdateModel.fromJson(Map<String, dynamic> json) {
    return VersionUpdateModel(
      minVersion: json['min_version'] as String?,
      latestVersion: json['latest_version'] as String?,
      updateType: json['update_type'] as String?,
      appStoreUrl: json['appstore_url'] as String?,
      playStoreUrl: json['playstore_url'] as String?,
    );
  }

  /// Convert to JSON for storage/API requests
  Map<String, dynamic> toJson() => {
    'min_version': minVersion,
    'latest_version': latestVersion,
    'update_type': updateType,
    'appstore_url': appStoreUrl,
    'playstore_url': playStoreUrl,
  };

  /// Check if force update is required
  /// Force update whenever any update is available (current < latest)
  bool get isForceUpdateRequired {
    // 1. If current version is below the minimum required version, it's a force update
    if (currentVersion != null && minVersion != null) {
      if (compareVersions(currentVersion!, minVersion!) < 0) return true;
    }

    // 2. Otherwise, check the update_type flag from backend
    // Only force if type is 'force' AND there is a newer version
    if (updateType?.toLowerCase() == 'force') {
      if (currentVersion != null && latestVersion != null) {
        return compareVersions(currentVersion!, latestVersion!) < 0;
      }
      return true;
    }

    return false;
  }

  /// Check if optional update is available
  bool get isOptionalUpdateAvailable {
    return updateType?.toLowerCase() == 'optional';
  }

  /// Compare two version strings (e.g., "1.2.3")
  /// Returns:
  ///   -1 if version1 < version2
  ///    0 if version1 == version2
  ///    1 if version1 > version2
  static int compareVersions(String version1, String version2) {
    final v1Parts = version1.split('.').map((e) {
      // Handle versions with build numbers like "1.7.10+21"
      final cleanPart = e.split('+')[0];
      return int.tryParse(cleanPart) ?? 0;
    }).toList();

    final v2Parts = version2.split('.').map((e) {
      final cleanPart = e.split('+')[0];
      return int.tryParse(cleanPart) ?? 0;
    }).toList();

    // Pad with zeros to make same length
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
