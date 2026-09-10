import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/features/profile/data/models/profile_model.dart';
import 'package:unity/features/profile/data/models/follower_model.dart';
import 'package:unity/features/profile/data/models/profile_view_model.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:http/http.dart' as http;
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/features/profile/data/models/activity_summary_model.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileModel> getProfile();
  Future<ProfileModel> getMemberDetail(String id);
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
  ProfileModel? getCachedProfile();
  Future<void> updateOnlineStatus(bool isOnline);
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus();
  Future<void> followUser(String userId);
  Future<void> unfollowUser(String userId);
  Future<void> connectUser(String userId);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<void> removeConnection(String userId);
  Future<void> cancelConnectionRequest(String userId);
  Future<FollowerResponseModel> getFollowers(String userId);
  Future<ActivitySummaryModel> getActivitySummary(String userId);
  Future<ProfileViewsResponseModel> getProfileViews({int page = 1, int perPage = 15});
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  static ProfileModel? _cachedProfile;

  static void clearCache() {
    _cachedProfile = null;
  }

  final ProfileService _profileService = ProfileService();
  final PostService _postService = PostService();
  final ConnectionService _connectionService = ConnectionService();
  final AccessControlService _accessControl = AccessControlService();
  final ApiService _apiService = ApiService();
  final CircleService _circleService = CircleService();
  final PeerService _peerService = PeerService();

  @override
  Future<ProfileViewsResponseModel> getProfileViews({int page = 1, int perPage = 15}) async {
    final response = await _apiService.get(
      '${ApiEndpoints.profileViewsHistory}?page=$page&per_page=$perPage',
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final dataMap = decoded is Map<String, dynamic>
          ? (decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded)
          : <String, dynamic>{};
      return ProfileViewsResponseModel.fromJson(dataMap);
    }
    throw Exception(_apiService.extractErrorMessage(response));
  }

  @override
  Future<List<CircleJoinEntity>> getJoinedCircles() async {
    try {
      final circles = await _circleService.fetchMyCircles();
      return circles
          .map(
            (c) => CircleJoinEntity(
              id: c.id,
              name: c.name,
              logoUrl: c.icon,
              joinedAt: c.lastMessageTime ?? DateTime.now(), // Fallback
              endsAt: null, // CircleModel doesn't have expiry info directly
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<ProfileModel> getProfile() async {
    final result = await _profileService.getProfile();
    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>;
      await AccessControlService.initFromProfile(data);

      // Fetch latest milestone data to count total badges accurately
      try {
        final userId = data['id']?.toString() ?? data['user_id']?.toString();
        if (userId != null && userId.isNotEmpty) {
          final milestoneResp = await _apiService.get(
            ApiEndpoints.latestMilestone(userId),
            requiresAuth: true,
          );
          if (milestoneResp.statusCode == 200 || milestoneResp.statusCode == 201) {
            final milestonePayload = jsonDecode(milestoneResp.body);
            if (milestonePayload is Map<String, dynamic> && milestonePayload['data'] != null) {
              final mData = milestonePayload['data'];
              if (mData is Map<String, dynamic> && mData['badges'] is Map<String, dynamic>) {
                final badgesMap = mData['badges'] as Map<String, dynamic>;
                int count = 0;
                if (badgesMap['life_impact'] is List) {
                  count += (badgesMap['life_impact'] as List).length;
                }
                if (badgesMap['coins'] is List) {
                  count += (badgesMap['coins'] as List).length;
                }
                if (badgesMap['member_introduction'] is List) {
                  count += (badgesMap['member_introduction'] as List).length;
                }
                data['badges'] = count;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('[ProfileRemoteDS] Failed to load milestone badges count: $e');
      }

      final model = ProfileModel.fromJson(data, isOwnProfile: true);
      _cachedProfile = model;

      // Persist referral code if present
      if (model.referralCode != null && model.referralCode!.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('referral_code', model.referralCode!);
      }

      return model;
    }
    throw Exception(result['message'] ?? result['error'] ?? 'Failed to fetch profile');
  }

  @override
  ProfileModel? getCachedProfile() => _cachedProfile;

  @override
  Future<ProfileModel> getMemberDetail(String id) async {
    final detail = await _connectionService.getMemberDetail(id);

    String? status = detail.connectionStatus;

    // If status is not provided by the main detail API, perform thorough checks like the legacy screen did
    if (status == null || status.isEmpty || status == 'none') {
      try {
        // Run all three connection checks in parallel
        final results = await Future.wait([
          _connectionService.getMyConnections(),
          _connectionService.getConnectionRequests(),
          _apiService.get('/connections/sent', requiresAuth: true),
        ]);

        final connections = results[0] as List<MemberListItem>;
        final requests = results[1] as List<ConnectionRequest>;
        final sentResponse = results[2] as http.Response;

        final isConnected = connections.any((conn) => conn.id == id);

        if (isConnected) {
          status = 'connected';
        } else {
          final hasReceived = requests.any((req) => req.requester.id == id);

          if (hasReceived) {
            status = 'pending';
          } else {
            if (sentResponse.statusCode == 200 ||
                sentResponse.statusCode == 201) {
              final sentData = jsonDecode(sentResponse.body);
              List<dynamic> sentItems = [];
              if (sentData is Map && sentData.containsKey('data')) {
                final d = sentData['data'];
                if (d is List) {
                  sentItems = d;
                } else if (d is Map && d.containsKey('items')) {
                  sentItems = d['items'] as List;
                } else if (d is Map && d.containsKey('data')) {
                  if (d['data'] is List) sentItems = d['data'] as List;
                }
              } else if (sentData is List) {
                sentItems = sentData;
              }

              final hasSent = sentItems.any((item) {
                if (item is Map) {
                  final addressee = item['addressee'];
                  if (addressee != null && addressee is Map) {
                    return addressee['id']?.toString() == id;
                  }
                  final toUser = item['to_user'] ?? item['user'];
                  if (toUser != null && toUser is Map) {
                    return toUser['id']?.toString() == id;
                  }
                }
                return false;
              });

              if (hasSent) {
                status = 'pending';
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Error checking connection status in datasource: $e');
      }
    }

    bool isFollowing = detail.isFollowing;
    int followersCount = detail.followersCount;
    try {
      final prefs = await SharedPreferences.getInstance();
      final locallyFollowed = prefs.getStringList('locally_followed_ids') ?? [];
      final locallyUnfollowed = prefs.getStringList('locally_unfollowed_ids') ?? [];
      if (locallyFollowed.contains(id)) {
        if (!detail.isFollowing) {
          isFollowing = true;
          followersCount = followersCount + 1;
        }
      } else if (locallyUnfollowed.contains(id)) {
        if (detail.isFollowing) {
          isFollowing = false;
          followersCount = (followersCount - 1).clamp(0, 999999);
        }
      }
    } catch (_) {}

    return ProfileModel(
      id: detail.id,
      fullName: detail.displayName,
      username: detail.publicProfileSlug,
      bio: detail.bio ?? '',
      avatar: detail.profilePhotoUrl ?? '',
      posts: detail.creativesCount,
      connections: detail.connectionsCount,
      badges: detail.connectionsCount,
      isOwnProfile: false,
      isFollowing: isFollowing,
      socialLinks: detail.socialLinks != null
          ? ProfileSocialLinks(
              facebook: detail.socialLinks!.facebook,
              instagram: detail.socialLinks!.instagram,
              linkedin: detail.socialLinks!.linkedin,
              website: detail.socialLinks!.website,
            )
          : null,
      membershipStatus: detail.membershipStatus,
      membershipStartsAt: detail.membershipStartsAt ?? detail.circleJoinedAt,
      membershipEndsAt: detail.membershipEndsAt ?? detail.circleExpiresAt,
      medalRank: detail.medalRank,
      companyName: detail.companyName,
      designation: detail.designation,
      businessType: detail.businessType,
      city: detail.city?.name,
      location: detail.city?.name,
      awards: detail.awards,
      rewards: detail.rewards,
      goals: detail.goals,
      achievements: detail.achievements,
      businessKeywords: detail.businessKeywords,
      skills: detail.skills,
      interests: detail.interests,
      joinedCircles: detail.joinedCircles,
      experienceYears: detail.experienceYears,
      experienceSummary: detail.experienceSummary,
      connectionsCount: detail.connectionsCount,
      followersCount: followersCount,
      followingCount: detail.followingCount,
      meetingsDoneCount: detail.meetingsDoneCount,
      coinsBalance: detail.coinsBalance,
      contactVisibility: detail.contactVisibility,
      creativesCount: detail.creativesCount,
      connectionStatus: status ?? 'none',
      coverPhotoId: detail.coverPhotoUrl,
      email: detail.email,
      phone: detail.phone,
      state: detail.state,
      country: detail.country,
      preferredLanguage: detail.preferredLanguage,
      businessSubCategory: detail.businessSubCategory,
      companyType: detail.companyType,
      media: detail.media,
      yearOfEstablishment: detail.yearOfEstablishment,
      annualRevenueRange: detail.annualRevenueRange,
      numberOfEmployees: detail.numberOfEmployees,
      gstNumber: detail.gstNumber,
      businessWebsite: detail.businessWebsite,
      superpower: detail.superpower,
      iCanHelpWith: detail.iCanHelpWith,
      iAmLookingFor: detail.iAmLookingFor,
      productsServicesOffered: detail.productsServicesOffered,
      secondaryMobile: detail.secondaryMobile,
      businessAddress: detail.businessAddress,
      businessCity: detail.businessCity,
      businessState: detail.businessState,
      businessPincode: detail.businessPincode,
      businessCountry: detail.businessCountry,
      googleMapsLatitude: detail.googleMapsLatitude,
      googleMapsLongitude: detail.googleMapsLongitude,
      industriesOfInterest: detail.industriesOfInterest,
      collaborationGoals: detail.collaborationGoals,
      preferredMeetingFormat: detail.preferredMeetingFormat,
      willingToMentor: detail.willingToMentor,
      openToCrossCityCollaboration: detail.openToCrossCityCollaboration,
      openToSpeakingAtEvents: detail.openToSpeakingAtEvents,
      introVideoId: detail.introVideoId,
      introVideoUrl: detail.introVideoUrl,
    );
  }

  @override
  Future<List<PostModel>> getUserPosts(
    String id, {
    bool isOwnProfile = false,
  }) async {
    final result = isOwnProfile
        ? await _postService.fetchCurrentUserPosts()
        : await _postService.fetchUserPosts(id);

    if (result['success'] == true) {
      final items = result['data']?['items'] as List<dynamic>? ?? [];
      return items
          .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<ConnectionModel>> getMyConnections() async {
    final members = await _connectionService.getMyConnections();
    return members
        .map(
          (m) => ConnectionModel(
            id: m.id,
            name: m.displayName,
            avatar: m.profilePhotoUrl ?? '',
            company: m.companyName,
            medalRank: m.medalRank,
            category: m.category,
            isVerified: m.isVerified,
          ),
        )
        .toList();
  }

  @override
  Future<void> refreshMembership() async {
    await AccessControlService.refreshFromServerIfPossible();
  }

  @override
  Future<String?> getReferralCode() async {
    // 1. Try persistent cache first for immediate return
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('referral_code');
    if (cached != null && cached.isNotEmpty) {
      // Return cached but still trigger refresh in background if needed
      // (Optional: implement background refresh logic)
      return cached;
    }

    // 2. Fetch from API
    final response = await _apiService.post(
      '/referrals/generate',
      body: {},
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final payload = data['data'];
      String? code;
      if (payload is Map) {
        code =
            payload['referral_code']?.toString() ?? payload['code']?.toString();
      } else if (payload != null) {
        code = payload.toString();
      }

      if (code != null && code.isNotEmpty) {
        await prefs.setString('referral_code', code);
        return code;
      }
    }
    return null;
  }

  @override
  Future<String?> generateReferralCode() async {
    final response = await _apiService.post('/referrals/generate', body: {});
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final payload = data['data'];
      if (payload is Map) {
        return payload['referral_code']?.toString() ??
            payload['code']?.toString();
      } else if (payload != null) {
        return payload.toString();
      }
    }
    return null;
  }

  @override
  Future<int> getMyFollowersCount() async {
    final result = await _profileService.getMyFollowersCount();
    if (result['success'] == true) {
      final followersCount = result['followers_count'];
      if (followersCount is int) {
        return followersCount;
      }
      if (followersCount != null) {
        return int.tryParse(followersCount.toString()) ?? 0;
      }
    }
    return 0;
  }

  @override
  Future<void> updateProfile({
    ProfileEntity? profile,
    Map<String, dynamic>? data,
  }) async {
    final result = await _profileService.updateProfile(
      profile: profile,
      data: data,
    );

    if (result['success'] != true) {
      throw Exception(result['message'] ?? 'Failed to update profile');
    }
  }

  @override
  Future<String> uploadFile(File file) async {
    final result = await _profileService.uploadFile(file);
    if (result['success'] == true) {
      return result['file_id'] as String;
    }
    throw Exception(result['message'] ?? 'Failed to upload file');
  }

  @override
  Future<File?> downloadImageFromUrl(String url) async {
    return await _profileService.downloadImageFromUrl(url);
  }

  @override
  Future<void> updateOnlineStatus(bool isOnline) async {
    final result = await _profileService.updateOnlineStatus(isOnline);
    if (result['success'] != true) {
      throw Exception(result['message'] ?? 'Failed to update online status');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus() async {
    final result = await _profileService.getConnectionsOnlineStatus();
    if (result['success'] == true) {
      final data = result['data'];
      if (data is List) {
        return data.cast<Map<String, dynamic>>();
      }
    }
    return [];
  }

  @override
  Future<void> followUser(String userId) async {
    final result = await _profileService.followUser(userId);
    if (result['status'] != true && result['success'] != true) {
      throw Exception(result['message'] ?? 'Failed to follow user');
    }
  }

  @override
  Future<void> unfollowUser(String userId) async {
    final result = await _profileService.unfollowUser(userId);
    if (result['status'] != true && result['success'] != true) {
      throw Exception(result['message'] ?? 'Failed to unfollow user');
    }
  }

  @override
  Future<void> connectUser(String userId) async {
    await _connectionService.sendConnectionRequest(userId);
  }

  @override
  Future<void> blockUser(String userId) async {
    final result = await _peerService.blockPeer(userId);
    if (!result) {
      throw Exception('Failed to block user');
    }
  }

  @override
  Future<void> unblockUser(String userId) async {
    final result = await _peerService.unblockPeer(userId);
    if (!result) {
      throw Exception('Failed to unblock user');
    }
  }

  @override
  Future<void> removeConnection(String userId) async {
    await _connectionService.deleteConnection(userId);
  }

  @override
  Future<void> cancelConnectionRequest(String userId) async {
    await _connectionService.cancelConnectionRequestByMemberId(userId);
  }

  @override
  Future<FollowerResponseModel> getFollowers(String userId) async {
    final result = await _profileService.getFollowers(userId);
    if (result['success'] == true) {
      return FollowerResponseModel.fromJson(result['data']);
    }
    throw Exception(result['message'] ?? 'Failed to fetch followers');
  }

  @override
  Future<ActivitySummaryModel> getActivitySummary(String userId) async {
    final response = await _apiService.get(
      '/users/$userId/activity-summary',
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return ActivitySummaryModel.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to fetch activity summary');
  }
}
