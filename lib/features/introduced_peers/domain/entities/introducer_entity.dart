class IntroducerEntity {
  final String id;
  final String publicProfileSlug;
  final String firstName;
  final String lastName;
  final String displayName;
  final String companyName;
  final String designation;
  final String email;
  final String? phone;
  final String? city;
  final String membershipStatusLabel;
  final String? profilePhotoUrl;
  final String? level4Category;

  const IntroducerEntity({
    required this.id,
    required this.publicProfileSlug,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    required this.companyName,
    required this.designation,
    required this.email,
    this.phone,
    this.city,
    required this.membershipStatusLabel,
    this.profilePhotoUrl,
    this.level4Category,
  });

  String get fullName {
    if (displayName.isNotEmpty) return displayName;
    final name = '$firstName $lastName'.trim();
    return name.isNotEmpty ? name : 'Introducer Member';
  }
}
