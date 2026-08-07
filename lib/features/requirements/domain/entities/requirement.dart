class Requirement {
  final String id;
  final String? postId;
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
    this.postId,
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

  Requirement copyWith({
    String? id,
    String? postId,
    String? subject,
    String? description,
    List<RequirementMedia>? media,
    String? cityName,
    String? regionLabel,
    String? category,
    String? status,
    String? submittedAt,
    RequirementUser? user,
  }) {
    return Requirement(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      media: media ?? this.media,
      cityName: cityName ?? this.cityName,
      regionLabel: regionLabel ?? this.regionLabel,
      category: category ?? this.category,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      user: user ?? this.user,
    );
  }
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
