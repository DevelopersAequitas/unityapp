class ProfileViewerEntity {
  final String id;
  final String name;
  final String? profileImageUrl;
  final String? companyName;
  final String? designation;
  final String? category;
  final String? city;
  final String? country;
  final String? timezone;
  final String? industry;
  final int lifeImpactedCount;
  final bool isVerified;
  final Map<String, dynamic> rawJson;

  const ProfileViewerEntity({
    required this.id,
    required this.name,
    this.profileImageUrl,
    this.companyName,
    this.designation,
    this.category,
    this.city,
    this.country,
    this.timezone,
    this.industry,
    this.lifeImpactedCount = 0,
    this.isVerified = false,
    this.rawJson = const {},
  });

  String get displayName => name;
  String? get profilePhotoUrl => profileImageUrl;
  String? get cityName => city;
  String? get level4Category => category;
  int get impactScore => lifeImpactedCount;
}

class ProfileViewItemEntity {
  final String id;
  final DateTime? viewedAt;
  final ProfileViewerEntity viewer;

  const ProfileViewItemEntity({
    required this.id,
    this.viewedAt,
    required this.viewer,
  });
}

class ProfileViewsResponseEntity {
  final int totalViews;
  final List<ProfileViewItemEntity> views;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const ProfileViewsResponseEntity({
    required this.totalViews,
    required this.views,
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 15,
    this.total = 0,
  });

  bool get hasMore => currentPage < lastPage;
}
