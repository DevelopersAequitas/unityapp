import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/peers/domain/repositories/peers_repository.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/services/members_cache_service.dart';

class PeersRepositoryImpl implements PeersRepository {
  final ConnectionService connectionService;
  final PeerService peerService;
  final ApiService apiService;
  final StorageService storageService;

  PeersRepositoryImpl({
    required this.connectionService,
    required this.peerService,
    required this.apiService,
    required this.storageService,
  });

  @override
  Future<List<MemberListItem>> getDiscoverPeers({
    int page = 1,
    int? limit,
  }) async {
    return await connectionService.getAllMembers(
      page: page,
      limit: limit ?? 30,
    );
  }

  @override
  Future<PaginatedMembersResult> getDiscoverPeersPaginated({
    int page = 1,
    int? limit,
  }) async {
    return await connectionService.getMembersPaginated(
      page: page,
      limit: limit ?? 30,
    );
  }

  @override
  Future<List<MemberListItem>> searchPeers(String query) async {
    return await connectionService.searchMembers(query);
  }

  @override
  Future<List<MemberListItem>> getCachedDiscoverPeers() async {
    return await connectionService.getCachedMembers();
  }

  @override
  Future<List<ConnectionModel>> getMyConnections() async {
    final members = await connectionService.getMyConnections();
    return members.map((m) {
      return ConnectionModel(
        id: m.id,
        name: m.displayName,
        avatar: m.profilePhotoUrl ?? '',
        company: m.companyName,
        description: m.city,
        medalRank: m.medalRank,
        profileMatch: m.profileMatch,
        lifeImpactedCount: m.lifeImpactedCount,
        category: m.category,
        isVerified: m.isVerified,
      );
    }).toList();
  }

  @override
  Future<List<ConnectionRequestModel>> getIncomingRequests() async {
    final requests = await connectionService.getConnectionRequests();
    List<Map<String, dynamic>> cachedMembers = MembersCacheService.instance.cachedMembers;
    if (cachedMembers.isEmpty) {
      try {
        cachedMembers = await MembersCacheService.instance.getMembers();
      } catch (_) {}
    }

    return requests.map((req) {
      final memberId = req.requester.id;
      Map<String, dynamic>? cachedMember;
      if (cachedMembers.isNotEmpty) {
        try {
          cachedMember = cachedMembers.firstWhere(
            (m) => m['id']?.toString() == memberId,
          );
        } catch (_) {}
      }

      String? city = req.requester.city;
      if (city == null || city.trim().isEmpty) {
        final rawCity = cachedMember?['city'] ?? cachedMember?['city_name'];
        if (rawCity is Map) {
          city = rawCity['name']?.toString() ?? rawCity['city_name']?.toString();
        } else {
          city = rawCity?.toString();
        }
      }

      String? company = req.requester.companyName;
      if (company == null || company.trim().isEmpty) {
        company = cachedMember?['company_name']?.toString() ??
            cachedMember?['company']?.toString() ??
            cachedMember?['business_name']?.toString();
      }

      String? designation = req.requester.designation;
      if (designation == null || designation.trim().isEmpty) {
        designation = cachedMember?['designation']?.toString() ??
            cachedMember?['position']?.toString() ??
            cachedMember?['professional_summary']?.toString();
      }

      String? category = req.requester.category;
      if (category == null || category.trim().isEmpty) {
        final cats = cachedMember?['categories'];
        if (cats is List && cats.isNotEmpty) {
          final List<String> segments = [];
          final cat = cats.first;
          if (cat is Map) {
            if (cat['level1_category']?['name'] != null) {
              segments.add(cat['level1_category']['name'].toString());
            }
            if (cat['level2_category']?['name'] != null) {
              segments.add(cat['level2_category']['name'].toString());
            }
          }
          if (segments.isNotEmpty) category = segments.join(' > ');
        }
        category ??= cachedMember?['level4_category']?.toString() ??
            cachedMember?['category']?.toString() ??
            cachedMember?['business_type']?.toString() ??
            cachedMember?['business_sub_category']?.toString() ??
            cachedMember?['industry']?.toString();
      }

      int? lifeImpactedCount = req.requester.lifeImpactedCount;
      if (lifeImpactedCount == null || lifeImpactedCount == 0) {
        final rawImpact = cachedMember?['life_impacted_count'] ??
            cachedMember?['total_life_impact'] ??
            cachedMember?['lifeImpactedCount'];
        if (rawImpact != null) {
          lifeImpactedCount = int.tryParse(rawImpact.toString());
        }
      }

      String name = req.requester.displayName;
      if (name.isEmpty || name == 'Unknown User') {
        name = cachedMember?['display_name']?.toString() ??
            cachedMember?['name']?.toString() ??
            '';
      }

      String avatar = req.requester.profilePhotoUrl ?? '';
      if (avatar.isEmpty) {
        avatar = cachedMember?['profile_photo_url']?.toString() ??
            cachedMember?['avatar']?.toString() ??
            '';
      }

      return ConnectionRequestModel(
        id: req.id,
        name: name,
        avatar: avatar,
        message: 'Would like to connect with you!',
        timestamp: req.createdAt,
        memberId: memberId,
        medalRank: req.requester.medalRank ?? cachedMember?['medal_rank']?.toString(),
        company: company,
        city: city,
        profileMatch: req.profileMatch ??
            (cachedMember?['profile_match'] != null
                ? ProfileMatchModel.fromJson(cachedMember!['profile_match'])
                : null),
        designation: designation,
        category: category,
        lifeImpactedCount: lifeImpactedCount,
        isVerified: req.requester.isVerified ||
            cachedMember?['is_verified'] == true ||
            cachedMember?['is_verified_peer'] == true,
      );
    }).toList();
  }

  @override
  Future<List<SentRequestModel>> getSentRequests() async {
    final response = await apiService.get(
      '/connections/sent',
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      // debugPrint('DEBUG: Sent Requests Data: $data');
      List<dynamic> items = [];
      if (data is Map<String, dynamic> && data.containsKey('data')) {
        if (data['data'] is List) {
          items = data['data'];
        } else if (data['data'] is Map && data['data'].containsKey('items')) {
          items = data['data']['items'];
        }
      }

      return items.map((item) {
        final member = item['addressee'] ?? item['member'] ?? {};
        return SentRequestModel(
          id: item['id']?.toString() ?? '',
          name: member['display_name']?.toString() ?? '',
          avatar:
              member['profile_photo_url']?.toString() ?? '',
          status: item['status']?.toString() ?? 'Pending',
          timestamp:
              DateTime.tryParse(item['created_at']?.toString() ?? '') ??
              DateTime.now(),
          memberId: member['id']?.toString() ?? '',
          companyName: member['company_name']?.toString(),
          medalRank: member['medal_rank']?.toString(),
          profileMatch: item['profile_match'] != null
              ? ProfileMatchModel.fromJson(
                  item['profile_match'] as Map<String, dynamic>,
                )
              : null,
        );
      }).toList();
    }
    return [];
  }

  @override
  Future<void> acceptConnectionRequest(String requesterId) async {
    await connectionService.acceptConnectionRequest(requesterId);
  }

  @override
  Future<void> declineConnectionRequest(String requestId) async {
    // Decline incoming request by deleting connection status using requester's ID
    await connectionService.deleteConnection(requestId);
  }

  @override
  Future<void> cancelSentRequest(String requestId) async {
    await connectionService.cancelConnectionRequest(requestId);
  }

  @override
  Future<void> blockPeer(String userId) async {
    await peerService.blockPeer(userId);
  }

  @override
  Future<void> unblockPeer(String userId) async {
    await peerService.unblockPeer(userId);
  }

  @override
  Future<Set<String>> getBlockedUserIds() async {
    final blocked = await peerService.getBlockedPeers();
    return blocked
        .map((item) => item['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  @override
  Future<String?> getCurrentUserId() async {
    return await storageService.getUserId();
  }

  @override
  Future<Set<String>> getFollowingUserIds() async {
    try {
      // debugPrint('DEBUG: Fetching following list from /me/following');
      final response = await apiService.get(
        ApiEndpoints.myFollowing,
        requiresAuth: true,
      );
      // debugPrint(
      //   'DEBUG: Following List Response Status: ${response.statusCode}',
      // );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        // debugPrint('DEBUG: Following List Data: $data');
        List<dynamic> items = [];
        if (data is Map && data.containsKey('data')) {
          final d = data['data'];
          if (d is List) {
            items = d;
          } else if (d is Map && d.containsKey('items')) {
            items = d['items'] as List;
          }
        } else if (data is List) {
          items = data;
        }

        final ids = items
            .map((item) {
              // Robust parsing: check for nested user object or direct ID
              final user =
                  item['to_user'] ??
                  item['following_user'] ??
                  item['user'] ??
                  item;
              final id = user['id']?.toString() ?? '';
              // debugPrint(
              //   'DEBUG: Found following user ID: $id (from item: $item)',
              // );
              return id;
            })
            .where((id) => id.isNotEmpty)
            .toSet();
        // debugPrint('DEBUG: Final followedUserIds Set: $ids');

        // Retrieve locally followed/pending IDs and merge them
        try {
          final prefs = await SharedPreferences.getInstance();
          final locallyFollowed =
              prefs.getStringList('locally_followed_ids') ?? [];
          if (locallyFollowed.isNotEmpty) {
            // debugPrint(
            //   'DEBUG: Merging locally followed/pending IDs: $locallyFollowed',
            // );
            ids.addAll(locallyFollowed);
          }
          final locallyUnfollowed =
              prefs.getStringList('locally_unfollowed_ids') ?? [];
          if (locallyUnfollowed.isNotEmpty) {
            ids.removeAll(locallyUnfollowed);
          }
        } catch (e) {
          debugPrint('DEBUG: Error reading locally followed IDs: $e');
        }

        // debugPrint('DEBUG: Final followedUserIds Set (after merge): $ids');
        return ids;
      }
    } catch (e) {
      debugPrint('Error fetching following list: $e');
    }
    return {};
  }

  @override
  Future<int?> getNearbyPeersCount() async {
    try {
      final response = await apiService.get(
        ApiEndpoints.peersCount500km,
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data']['count'] as int?;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching nearby peers count: $e');
      return null;
    }
  }
}
