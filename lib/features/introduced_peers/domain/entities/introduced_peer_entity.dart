class IntroducedPeerEntity {
  final String id;
  final String publicProfileSlug;
  final String firstName;
  final String lastName;
  final String displayName;
  final String companyName;
  final String designation;
  final String email;
  final String? phone;
  final String? introducedBy;
  final IntroducedByUserEntity? introducedByUser;
  final String? city;
  final String membershipStatusLabel;
  final int coinsBalance;
  final int totalLifeImpact;
  final String? profilePhotoUrl;
  final String? level4Category;
  final String? activeCircleName;
  final DateTime? createdAt;
  final bool isPendingApproval;

  const IntroducedPeerEntity({
    required this.id,
    required this.publicProfileSlug,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    required this.companyName,
    required this.designation,
    required this.email,
    this.phone,
    this.introducedBy,
    this.introducedByUser,
    this.city,
    required this.membershipStatusLabel,
    required this.coinsBalance,
    required this.totalLifeImpact,
    this.profilePhotoUrl,
    this.level4Category,
    this.activeCircleName,
    this.createdAt,
    this.isPendingApproval = false,
  });

  String get fullName {
    if (displayName.isNotEmpty) return displayName;
    final name = '$firstName $lastName'.trim();
    return name.isNotEmpty ? name : 'Peer Member';
  }
}

class IntroducedByUserEntity {
  final String id;
  final String name;
  final String? profilePhotoUrl;

  const IntroducedByUserEntity({
    required this.id,
    required this.name,
    this.profilePhotoUrl,
  });
}
