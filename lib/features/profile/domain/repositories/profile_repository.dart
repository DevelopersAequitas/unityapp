import 'dart:io';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

abstract class ProfileRepository {
  Future<ProfileEntity> getProfile();
  Future<ProfileEntity> getMemberDetail(String id);
  Future<ActivitySummaryEntity> getActivitySummary(String userId);
  Future<List<PostModel>> getUserPosts(String id, {bool isOwnProfile = false});
  Future<List<ConnectionModel>> getMyConnections();
  Future<void> refreshMembership();
  Future<String?> getReferralCode();
  Future<String?> generateReferralCode();
  Future<List<CircleJoinEntity>> getJoinedCircles();
  Future<int> getMyFollowersCount();
  Future<void> updateProfile({
    ProfileEntity? profile,
    Map<String, dynamic>? data,
  });
  Future<String> uploadFile(File file);
  Future<File?> downloadImageFromUrl(String url);
  ProfileEntity? getCachedProfile();
  Future<void> updateOnlineStatus(bool isOnline);
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus();
  Future<void> followUser(String userId);
  Future<void> unfollowUser(String userId);
  Future<void> connectUser(String userId);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<void> removeConnection(String userId);
  Future<void> cancelConnectionRequest(String userId);
  Future<FollowerResponseEntity> getFollowers(String userId);
  Future<ProfileViewsResponseEntity> getProfileViews({int page = 1, int perPage = 15});
}
