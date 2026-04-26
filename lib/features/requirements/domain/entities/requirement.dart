class Requirement {
  final String id;
  final String subject;
  final String description;
  final List<RequirementMedia> media;
  final String? cityName;
  final String? regionLabel;
  final String? category;
  final String status;
  final String submittedAt;
  final RequirementUser? user;

  Requirement({
    required this.id,
    required this.subject,
    required this.description,
    required this.media,
    this.cityName,
    this.regionLabel,
    this.category,
    required this.status,
    required this.submittedAt,
    this.user,
  });

  bool get isOpen => status == 'open';
}

class RequirementMedia {
  final String id;
  final String? url;

  RequirementMedia({required this.id, this.url});
}

class RequirementUser {
  final String id;
  final String fullName;
  final String? avatar;
  final bool isConnected;

  RequirementUser({
    required this.id,
    required this.fullName,
    this.avatar,
    this.isConnected = false,
  });
}
