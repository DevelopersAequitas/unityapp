import '../../domain/entities/mentor_submission.dart';

class MentorSubmissionModel extends MentorSubmission {
  const MentorSubmissionModel({
    super.id,
    required super.firstName,
    required super.lastName,
    required super.email,
    required super.phone,
    required super.city,
    required super.linkedinProfile,
    super.status,
    super.createdAt,
  });

  factory MentorSubmissionModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final createdStr = json['created_at']?.toString();
    if (createdStr != null && createdStr.isNotEmpty) {
      try {
        parsedDate = DateTime.parse(createdStr);
      } catch (_) {}
    }

    return MentorSubmissionModel(
      id: json['id']?.toString(),
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      linkedinProfile: (json['linkedin_profile'] ??
              json['linkedin_url'] ??
              json['linkedin_profile_url'] ??
              '')
          .toString(),
      status: json['status']?.toString(),
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'city': city,
      'linkedin_profile': linkedinProfile,
      'linkedin_url': linkedinProfile,
      'linkedin_profile_url': linkedinProfile,
    };
  }
}
