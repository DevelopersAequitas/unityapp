import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';

class LeadershipFormSubmissionModel extends LeadershipFormSubmission {
  const LeadershipFormSubmissionModel({
    required super.id,
    required super.applyingFor,
    super.referredName,
    required super.leadershipRoles,
    required super.submittedAt,
    required super.status,
  });

  factory LeadershipFormSubmissionModel.fromJson(Map<String, dynamic> json) {
    final roles = json['leadership_roles'];
    List<String> rolesList = [];
    if (roles is List) {
      rolesList = roles.map((e) => e.toString()).toList();
    } else if (roles != null) {
      rolesList = [roles.toString()];
    }

    return LeadershipFormSubmissionModel(
      id: json['id']?.toString() ?? '',
      applyingFor: json['applying_for']?.toString() ?? '',
      referredName: json['referred_name']?.toString(),
      leadershipRoles: rolesList,
      submittedAt: DateTime.tryParse(json['submitted_at']?.toString() ?? json['created_at']?.toString() ?? '') ?? DateTime.now(),
      status: json['status']?.toString() ?? 'submitted',
    );
  }
}
