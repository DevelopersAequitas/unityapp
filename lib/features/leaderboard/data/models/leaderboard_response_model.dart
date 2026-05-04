import 'leaderboard_member_model.dart';

class LeaderboardResponseModel {
  final bool success;
  final String? message;
  final String leaderboardType;
  final int total;
  final List<LeaderboardMemberModel> members;

  LeaderboardResponseModel({
    required this.success,
    this.message,
    required this.leaderboardType,
    required this.total,
    required this.members,
  });

  factory LeaderboardResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final membersJson = data['members'] as List<dynamic>;
    
    return LeaderboardResponseModel(
      success: json['success'] ?? false,
      message: json['message'],
      leaderboardType: data['leaderboard_type'] ?? '',
      total: data['total'] ?? 0,
      members: membersJson
          .map((e) => LeaderboardMemberModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
