import 'package:equatable/equatable.dart';

class LeadershipFormSubmission extends Equatable {
  final String id;
  final String applyingFor;
  final String? referredName;
  final List<String> leadershipRoles;
  final DateTime submittedAt;
  final String status;

  const LeadershipFormSubmission({
    required this.id,
    required this.applyingFor,
    this.referredName,
    required this.leadershipRoles,
    required this.submittedAt,
    required this.status,
  });

  @override
  List<Object?> get props => [id, applyingFor, referredName, leadershipRoles, submittedAt, status];
}
