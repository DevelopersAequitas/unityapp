class TopIntroducerEntity {
  final String id;
  final String name;
  final String firstName;
  final String lastName;
  final String? city;
  final String? business;
  final int totalLifeImpact;
  final String? profilePhotoImage;
  final String? designation;
  final String? level4Category;
  final bool isBookmark;
  final int rank;
  final int introducedMembersCount;

  const TopIntroducerEntity({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    this.city,
    this.business,
    required this.totalLifeImpact,
    this.profilePhotoImage,
    this.designation,
    this.level4Category,
    this.isBookmark = false,
    required this.rank,
    required this.introducedMembersCount,
  });

  String get fullName {
    if (name.isNotEmpty) return name;
    final formatted = '$firstName $lastName'.trim();
    return formatted.isNotEmpty ? formatted : 'Member';
  }
}
