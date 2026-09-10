import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;

  ProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<ProfileEntity> getProfile() async {
    return await remoteDataSource.getProfile();
  }

  @override
  Future<ProfileEntity> getMemberDetail(String id) async {
    return await remoteDataSource.getMemberDetail(id);
  }

  @override
  Future<ActivitySummaryEntity> getActivitySummary(String userId) async {
    return await remoteDataSource.getActivitySummary(userId);
  }

  @override
  Future<List<PostModel>> getUserPosts(
    String id, {
    bool isOwnProfile = false,
  }) async {
    return await remoteDataSource.getUserPosts(id, isOwnProfile: isOwnProfile);
  }

  @override
  Future<List<ConnectionModel>> getMyConnections() async {
    return await remoteDataSource.getMyConnections();
  }

  @override
  Future<void> refreshMembership() async {
    await remoteDataSource.refreshMembership();
  }

  @override
  Future<String?> getReferralCode() async {
    return await remoteDataSource.getReferralCode();
  }

  @override
  Future<String?> generateReferralCode() async {
    return await remoteDataSource.generateReferralCode();
  }

  @override
  Future<List<CircleJoinEntity>> getJoinedCircles() async {
    return await remoteDataSource.getJoinedCircles();
  }

  @override
  Future<int> getMyFollowersCount() async {
    return await remoteDataSource.getMyFollowersCount();
  }

  @override
  Future<void> updateProfile({
    ProfileEntity? profile,
    Map<String, dynamic>? data,
  }) async {
    await remoteDataSource.updateProfile(
      profile: profile,
      data: data,
    );
  }

  @override
  Future<String> uploadFile(File file) async {
    return await remoteDataSource.uploadFile(file);
  }

  @override
  Future<File?> downloadImageFromUrl(String url) async {
    return await remoteDataSource.downloadImageFromUrl(url);
  }

  @override
  ProfileEntity? getCachedProfile() {
    return remoteDataSource.getCachedProfile();
  }

  @override
  Future<void> updateOnlineStatus(bool isOnline) async {
    await remoteDataSource.updateOnlineStatus(isOnline);
  }

  @override
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus() async {
    return await remoteDataSource.getConnectionsOnlineStatus();
  }

  @override
  Future<void> followUser(String userId) async {
    await remoteDataSource.followUser(userId);
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Add to followed list
      final followedList = prefs.getStringList('locally_followed_ids') ?? [];
      if (!followedList.contains(userId)) {
        followedList.add(userId);
        await prefs.setStringList('locally_followed_ids', followedList);
        debugPrint('DEBUG: Saved follow user ID $userId to locally_followed_ids');
      }
      
      // Remove from unfollowed list
      final unfollowedList = prefs.getStringList('locally_unfollowed_ids') ?? [];
      if (unfollowedList.contains(userId)) {
        unfollowedList.remove(userId);
        await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
        debugPrint('DEBUG: Removed follow user ID $userId from locally_unfollowed_ids');
      }
    } catch (e) {
      debugPrint('DEBUG: Error saving followed ID locally: $e');
    }
  }

  @override
  Future<void> unfollowUser(String userId) async {
    await remoteDataSource.unfollowUser(userId);
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Remove from followed list
      final followedList = prefs.getStringList('locally_followed_ids') ?? [];
      if (followedList.contains(userId)) {
        followedList.remove(userId);
        await prefs.setStringList('locally_followed_ids', followedList);
        debugPrint('DEBUG: Removed follow user ID $userId from locally_followed_ids');
      }
      
      // Add to unfollowed list
      final unfollowedList = prefs.getStringList('locally_unfollowed_ids') ?? [];
      if (!unfollowedList.contains(userId)) {
        unfollowedList.add(userId);
        await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
        debugPrint('DEBUG: Saved unfollow user ID $userId to locally_unfollowed_ids');
      }
    } catch (e) {
      debugPrint('DEBUG: Error removing followed ID locally: $e');
    }
  }

  @override
  Future<void> connectUser(String userId) async {
    await remoteDataSource.connectUser(userId);
  }

  @override
  Future<void> blockUser(String userId) async {
    await remoteDataSource.blockUser(userId);
  }

  @override
  Future<void> unblockUser(String userId) async {
    await remoteDataSource.unblockUser(userId);
  }

  @override
  Future<void> removeConnection(String userId) async {
    await remoteDataSource.removeConnection(userId);
  }

  @override
  Future<void> cancelConnectionRequest(String userId) async {
    await remoteDataSource.cancelConnectionRequest(userId);
  }

  @override
  Future<FollowerResponseEntity> getFollowers(String userId) async {
    return await remoteDataSource.getFollowers(userId);
  }

  @override
  Future<ProfileViewsResponseEntity> getProfileViews({int page = 1, int perPage = 15}) async {
    return await remoteDataSource.getProfileViews(page: page, perPage: perPage);
  }
}
