import 'package:unity/features/profile/domain/entities/profile_entity.dart';

class FollowerEntity {
  final String followId;
  final String status;
  final DateTime? requestedAt;
  final DateTime? acceptedAt;
  final ProfileEntity user;

  FollowerEntity({
    required this.followId,
    required this.status,
    this.requestedAt,
    this.acceptedAt,
    required this.user,
  });
}

class FollowerResponseEntity {
  final String userId;
  final int followersCount;
  final List<FollowerEntity> followers;

  FollowerResponseEntity({
    required this.userId,
    required this.followersCount,
    required this.followers,
  });
}
