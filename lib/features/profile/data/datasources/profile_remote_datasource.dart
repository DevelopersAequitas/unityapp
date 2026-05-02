import 'dart:convert';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/features/profile/data/models/profile_model.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileModel> getProfile();
  Future<ProfileModel> getMemberDetail(String id);
  Future<List<PostModel>> getUserPosts(String id, {bool isOwnProfile = false});
  Future<List<ConnectionModel>> getMyConnections();
  Future<void> refreshMembership();
  Future<String?> getReferralCode();
  Future<String?> generateReferralCode();
  Future<List<CircleJoinEntity>> getJoinedCircles();
  ProfileModel? getCachedProfile();
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  static ProfileModel? _cachedProfile;

  final ProfileService _profileService = ProfileService();
  final PostService _postService = PostService();
  final ConnectionService _connectionService = ConnectionService();
  final ApiService _apiService = ApiService();
  final CircleService _circleService = CircleService();

  @override
  Future<List<CircleJoinEntity>> getJoinedCircles() async {
    try {
      final circles = await _circleService.fetchMyCircles();
      return circles.map((c) => CircleJoinEntity(
        id: c.id,
        name: c.name,
        logoUrl: c.icon,
        joinedAt: c.lastMessageTime ?? DateTime.now(), // Fallback
        endsAt: null, // CircleModel doesn't have expiry info directly
      )).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<ProfileModel> getProfile() async {
    final result = await _profileService.getProfile();
    if (result['success'] == true) {
      final model = ProfileModel.fromJson(result['data'], isOwnProfile: true);
      _cachedProfile = model;
      return model;
    }
    throw Exception('Failed to fetch profile: ${result['error']}');
  }

  @override
  
  ProfileModel? getCachedProfile() => _cachedProfile;

  @override
  Future<ProfileModel> getMemberDetail(String id) async {
    final detail = await _connectionService.getMemberDetail(id);
    return ProfileModel(
      id: detail.id,
      fullName: detail.displayName,
      username: detail.publicProfileSlug,
      bio: detail.bio ?? '',
      avatar: detail.profilePhotoUrl ?? 'assets/peersuser.png',
      posts: 0,
      connections: detail.connectionsCount,
      badges: detail.connectionsCount, // Using connection count as a proxy if badges count not available separately
      isOwnProfile: false,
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
          .where(
            (post) =>
                post.type == PostType.image || post.type == PostType.video,
          )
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
            avatar: m.profilePhotoUrl ?? 'assets/peersuser.png',
            company: m.companyName,
            medalRank: m.medalRank,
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
    final response = await _apiService.post(
      '/referrals/generate',
      body: {},
      requiresAuth: true,
    );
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
}
