/// Model representing a single app changelog / release entry.
/// Matches backend API response from: GET /api/v1/app-releases
class AppChangelogModel {
  final String id;
  final String version;
  final String platform; // "android", "ios", "all"
  final String title;
  final String description;
  final List<String> features;
  final DateTime? releasedAt;

  // ── OS Version Gate ────────────────────────────────────────────────────────
  /// Minimum Android OS version required to use this release.
  /// e.g. "10", "12". Null means no Android OS requirement.
  final String? minAndroidVersion;

  /// Minimum iOS version required to use this release.
  /// e.g. "15.0", "16.1". Null means no iOS OS requirement.
  final String? minIosVersion;

  /// When true the app actively enforces the OS version check on startup.
  /// When false (default) the min version fields are informational only.
  final bool isOsUpdateRequired;

  AppChangelogModel({
    required this.id,
    required this.version,
    required this.platform,
    required this.title,
    required this.description,
    required this.features,
    this.releasedAt,
    this.minAndroidVersion,
    this.minIosVersion,
    this.isOsUpdateRequired = false,
  });

  factory AppChangelogModel.fromJson(Map<String, dynamic> json) {
    // platform can arrive as a List<dynamic> ["Android","iOS"] or a String "all"
    String platformStr = 'all';
    final rawPlatform = json['platform'];
    if (rawPlatform is String) {
      platformStr = rawPlatform.toLowerCase();
    } else if (rawPlatform is List && rawPlatform.isNotEmpty) {
      platformStr = rawPlatform.map((e) => e.toString().toLowerCase()).join(',');
    }

    return AppChangelogModel(
      id: json['id'] as String? ?? '',
      version: json['version'] as String? ?? '',
      platform: platformStr,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      releasedAt: json['released_at'] != null
          ? DateTime.tryParse(json['released_at'] as String)
          : null,
      minAndroidVersion: json['min_android_version'] as String?,
      minIosVersion: json['min_ios_version'] as String?,
      isOsUpdateRequired: json['is_os_update_required'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'version': version,
        'platform': platform,
        'title': title,
        'description': description,
        'features': features,
        'released_at': releasedAt?.toIso8601String(),
        'min_android_version': minAndroidVersion,
        'min_ios_version': minIosVersion,
        'is_os_update_required': isOsUpdateRequired,
      };
}
