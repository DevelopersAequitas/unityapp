import 'package:unity/features/profile/data/models/profile_model.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';

class FollowerModel extends FollowerEntity {
  FollowerModel({
    required super.followId,
    required super.status,
    super.requestedAt,
    super.acceptedAt,
    required super.user,
  });

  factory FollowerModel.fromJson(Map<String, dynamic> json) {
    return FollowerModel(
      followId: json['follow_id'] ?? '',
      status: json['status'] ?? '',
      requestedAt: json['requested_at'] != null 
          ? DateTime.tryParse(json['requested_at'].toString()) 
          : null,
      acceptedAt: json['accepted_at'] != null 
          ? DateTime.tryParse(json['accepted_at'].toString()) 
          : null,
      user: ProfileModel.fromJson(json['user'] ?? {}, isOwnProfile: false),
    );
  }
}

class FollowerResponseModel extends FollowerResponseEntity {
  FollowerResponseModel({
    required super.userId,
    required super.followersCount,
    required super.followers,
  });

  factory FollowerResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return FollowerResponseModel(
      userId: data['user_id']?.toString() ?? '',
      followersCount: data['followers_count'] is int 
          ? data['followers_count'] 
          : (int.tryParse(data['followers_count']?.toString() ?? '0') ?? 0),
      followers: (data['followers'] as List? ?? [])
          .map((e) => FollowerModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
