import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../highlights/data/models/introduced_peer_model.dart';
import '../../../home/data/models/timeline_item_model.dart';
import '../../../home/domain/entities/timeline_item_entity.dart';
import '../../../profile/data/models/profile_model.dart';
import '../../../../core/network/dio_client.dart';
import '../../../milestones/data/models/milestone_model.dart';
import '../models/bookmarked_peers_model_result.dart';
import '../models/geo_peer_model.dart';
import '../models/match_peer_model.dart';
import '../models/peer_model.dart';
import '../models/peer_request_model.dart';
import '../../../../core/utils/peer_name.dart';

abstract class PeersRemoteDataSource {
  Future<List<PeerModel>> getAllPeers({
    int page = 1,
    int limit = 20,
    String? search,
    String? sort,
  });

  Future<List<PeerModel>> getMyConnections({
    int page = 1,
    int limit = 20,
    String? search,
  });

  Future<List<PeerRequestModel>> getConnectionRequests({
    int page = 1,
    int limit = 20,
  });

  Future<List<PeerRequestModel>> getSentConnectionRequests({
    int page = 1,
    int limit = 20,
  });

  Future<List<GeoPeerModel>> getNearbyPeers({
    int page = 1,
    int limit = 20,
    double? radiusKm,
    double? latitude,
    double? longitude,
  });

  Future<List<MatchPeerModel>> getMatchPeers();

  Future<ProfileModel> getMemberProfile(String memberId);

  Future<List<TimelineItemEntity>> getMemberPosts(
    String memberId, {
    int page = 1,
  });

  Future<void> followUser(String userId);

  Future<void> unfollowUser(String userId);

  Future<void> sendConnectionRequest(String memberId);

  Future<void> acceptConnectionRequest(String requesterId);

  Future<void> declineConnectionRequest(String memberId);

  Future<void> removeConnection(String memberId);

  Future<void> cancelSentConnectionRequest(String requestId);

  Future<void> togglePeerBookmark(String memberId, bool isCurrentlyBookmarked);

  Future<BookmarkedPeersModelResult> getBookmarkedPeers({int page = 1, int limit = 15});

  Future<List<IntroducedPeerModel>> getMemberIntroducedPeers(String memberId);

  Future<List<BadgeDetailModel>> getPeerBadges(String peerId);

  Future<bool> blockPeer(String peerId, {String reason = 'Spam messages'});

  Future<bool> unblockPeer(String peerId);

  Future<List<Map<String, dynamic>>> getBlockedPeers();

  Future<bool> getPeerBlockStatus(String peerId);

  Future<String?> getPeerNote(String peerId);

  Future<void> savePeerNote(String peerId, String note);
}

class PeersRemoteDataSourceImpl implements PeersRemoteDataSource {
  final DioClient dioClient;

  PeersRemoteDataSourceImpl({required this.dioClient});

  Dio get _dio => dioClient.dio;

  @override
  Future<List<PeerModel>> getAllPeers({
    int page = 1,
    int limit = 20,
    String? search,
    String? sort,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'per_page': limit};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final response = await _dio.get(
      ApiEndpoints.membersLimited,
      queryParameters: queryParams,
    );

    return _extractPeerList(response.data);
  }

  @override
  Future<List<PeerModel>> getMyConnections({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'per_page': limit};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final response = await _dio.get(
      ApiEndpoints.connections,
      queryParameters: queryParams,
    );

    final peers = _extractPeerList(response.data);
    return peers.map((p) => p.copyWith(connectionStatus: 'connected')).toList();
  }

  @override
  Future<List<PeerRequestModel>> getConnectionRequests({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.connectionRequests,
      queryParameters: {'page': page, 'per_page': limit},
    );

    return _extractRequestList(response.data, isSent: false);
  }

  @override
  Future<List<PeerRequestModel>> getSentConnectionRequests({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.sentConnectionRequests,
      queryParameters: {'page': page, 'per_page': limit},
    );

    return _extractRequestList(response.data, isSent: true);
  }

  @override
  Future<List<GeoPeerModel>> getNearbyPeers({
    int page = 1,
    int limit = 20,
    double? radiusKm,
    double? latitude,
    double? longitude,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'per_page': limit};
    if (radiusKm != null && radiusKm > 0) {
      queryParams['radius_km'] = radiusKm;
      queryParams['radius'] = radiusKm;
    }
    if (latitude != null && latitude != 0) queryParams['latitude'] = latitude;
    if (longitude != null && longitude != 0) {
      queryParams['longitude'] = longitude;
    }

    final response = await _dio.get(
      ApiEndpoints.geoNearbyPeers,
      queryParameters: queryParams,
    );

    return _extractGeoPeerList(response.data);
  }

  @override
  Future<List<MatchPeerModel>> getMatchPeers() async {
    try {
      final futures = await Future.wait([
        _dio.get(
          ApiEndpoints.membersLimited,
          queryParameters: {'page': 1, 'per_page': 50},
        ),
        _dio.get(
          ApiEndpoints.sentConnectionRequests,
          queryParameters: {'page': 1, 'per_page': 100},
        ).catchError((_) => Response(requestOptions: RequestOptions(path: ''), data: null)),
        _dio.get(
          ApiEndpoints.connections,
          queryParameters: {'page': 1, 'per_page': 100},
        ).catchError((_) => Response(requestOptions: RequestOptions(path: ''), data: null)),
      ]);

      final members = _extractPeerList(futures[0].data);

      final sentRequests = _extractRequestList(futures[1].data, isSent: true);
      final excludedPeerIds = <String>{};
      for (final r in sentRequests) {
        if (r.peer.id.isNotEmpty) excludedPeerIds.add(r.peer.id);
        if (r.id.isNotEmpty) excludedPeerIds.add(r.id);
      }

      final connections = _extractPeerList(futures[2].data);
      for (final c in connections) {
        if (c.id.isNotEmpty) excludedPeerIds.add(c.id);
      }

      final filteredMembers = members.where((p) {
        if (excludedPeerIds.contains(p.id)) return false;
        final status = p.connectionStatus.toLowerCase().trim();
        if (status == 'connected' ||
            status == 'pending_sent' ||
            status == 'pending' ||
            status == 'requested' ||
            status == 'pending_received') {
          return false;
        }
        return true;
      }).toList();

      return filteredMembers.map((p) {
        return MatchPeerModel(
          peer: p,
          matchPercentage: (50 + (p.id.hashCode.abs() % 49)), // 50% to 99%
          matchReasons: [
            if (p.category != null && p.category!.isNotEmpty)
              'Shared Domain Focus: ${p.category}',
            if (p.city != null && p.city!.isNotEmpty) 'Based in ${p.city}',
            'High Collaborative Compatibility',
          ],
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<ProfileModel> getMemberProfile(String memberId) async {
    try {
      final response = await _dio.get(ApiEndpoints.member(memberId));
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] != null) {
        final inner = data['data'];
        if (inner is Map<String, dynamic>) {
          return ProfileModel.fromJson(inner);
        }
      }
      if (data is Map<String, dynamic>) {
        return ProfileModel.fromJson(data);
      }
    } catch (e) {
      // Fallback: If memberId is a referral code (e.g. from deep link https://peersglobal.com/app/register?ref=CODE)
      try {
        final refRes =
            await _dio.get(ApiEndpoints.validateReferralCode(memberId));
        final refData = refRes.data is Map<String, dynamic>
            ? (refRes.data['data'] is Map<String, dynamic>
                ? refRes.data['data']
                : refRes.data)
            : null;
        if (refData != null && refData['referrer'] is Map<String, dynamic>) {
          final realId = refData['referrer']['id']?.toString();
          if (realId != null && realId.isNotEmpty && realId != memberId) {
            final realRes = await _dio.get(ApiEndpoints.member(realId));
            final data = realRes.data;
            if (data is Map<String, dynamic> && data['data'] != null) {
              final inner = data['data'];
              if (inner is Map<String, dynamic>) {
                return ProfileModel.fromJson(inner);
              }
            }
            if (data is Map<String, dynamic>) {
              return ProfileModel.fromJson(data);
            }
          }
        }
      } catch (_) {}
      rethrow;
    }
    throw Exception('Failed to load member profile');
  }

  @override
  Future<List<TimelineItemEntity>> getMemberPosts(
    String memberId, {
    int page = 1,
  }) async {
    try {
      dynamic data;
      // 1. Primary: /users/{memberId}/posts
      try {
        final response = await _dio.get(
          ApiEndpoints.userPosts(memberId),
          queryParameters: {'page': page, 'per_page': 10},
        );
        if (response.statusCode == 200 || response.statusCode == 201) {
          data = response.data;
        }
      } catch (_) {}

      // 2. Fallback only if primary failed: /members/{memberId}/posts
      if (data == null) {
        try {
          final response = await _dio.get(
            '/members/$memberId/posts',
            queryParameters: {'page': page, 'per_page': 10},
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            data = response.data;
          }
        } catch (_) {}
      }

      if (data != null) {
        List? rawList;
        if (data is Map<String, dynamic>) {
          final inner = data['data'];
          if (inner is List) {
            rawList = inner;
          } else if (inner is Map<String, dynamic>) {
            rawList =
                (inner['items'] ?? inner['posts'] ?? inner['data']) as List?;
          } else if (data['items'] is List) {
            rawList = data['items'] as List?;
          } else if (data['posts'] is List) {
            rawList = data['posts'] as List?;
          }
        } else if (data is List) {
          rawList = data;
        }

        if (rawList != null) {
          return rawList
              .whereType<Map<String, dynamic>>()
              .map((json) => TimelineItemModel.fromJson(json).toEntity())
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> followUser(String userId) async {
    try {
      await _dio.post(ApiEndpoints.followUser(userId));
    } catch (error) {
      if (ActivityLimitsService.isLimitError(error)) rethrow;
      try {
        await _dio.post(ApiEndpoints.memberFollow(userId));
      } catch (e) {
        rethrow;
      }
    }
  }

  @override
  Future<void> unfollowUser(String userId) async {
    try {
      final res = await _dio.post(ApiEndpoints.unfollowUser(userId));
      if (res.data is Map && res.data['status'] == true) return;
    } catch (_) {}
    try {
      await _dio.delete(ApiEndpoints.unfollowUser(userId));
    } catch (_) {
      try {
        await _dio.delete(ApiEndpoints.followUser(userId));
      } catch (_) {
        try {
          await _dio.delete(ApiEndpoints.memberUnfollow(userId));
        } catch (_) {
          try {
            await _dio.delete(ApiEndpoints.memberFollow(userId));
          } catch (e) {
            rethrow;
          }
        }
      }
    }
  }

  @override
  Future<void> sendConnectionRequest(String memberId) async {
    await _dio.post(ApiEndpoints.memberConnections(memberId));
  }

  @override
  Future<void> acceptConnectionRequest(String requesterId) async {
    await _dio.post(ApiEndpoints.acceptConnection(requesterId));
  }

  @override
  Future<void> declineConnectionRequest(String memberId) async {
    await _dio.delete(ApiEndpoints.memberConnections(memberId));
  }

  @override
  Future<void> removeConnection(String memberId) async {
    await _dio.delete(ApiEndpoints.memberConnections(memberId));
  }

  @override
  Future<void> cancelSentConnectionRequest(String requestId) async {
    try {
      await _dio.delete(ApiEndpoints.cancelSentConnection(requestId));
    } catch (_) {
      try {
        await _dio.delete(ApiEndpoints.memberConnections(requestId));
      } catch (e) {
        rethrow;
      }
    }
  }

  @override
  Future<void> togglePeerBookmark(
    String memberId,
    bool isCurrentlyBookmarked,
  ) async {
    if (isCurrentlyBookmarked) {
      await _dio.delete(ApiEndpoints.memberBookmark(memberId));
    } else {
      await _dio.post(ApiEndpoints.memberBookmark(memberId));
    }
  }

  @override
  Future<BookmarkedPeersModelResult> getBookmarkedPeers({
    int page = 1,
    int limit = 15,
  }) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.bookmarkedPeers,
        queryParameters: {'page': page, 'per_page': limit},
      );
      final list = _extractPeerList(response.data);
      int total = list.length;
      int currentPage = page;
      int lastPage = 1;

      if (response.data is Map<String, dynamic>) {
        final d = response.data as Map<String, dynamic>;
        final tot = d['total'] ??
            d['total_users'] ??
            d['total_user'] ??
            d['meta']?['total'] ??
            d['pagination']?['total'];
        if (tot != null) {
          total = int.tryParse(tot.toString()) ?? list.length;
        }
        final lp = d['last_page'] ??
            d['meta']?['last_page'] ??
            d['pagination']?['last_page'];
        if (lp != null) {
          lastPage = int.tryParse(lp.toString()) ?? 1;
        }
        final cp = d['current_page'] ??
            d['meta']?['current_page'] ??
            d['pagination']?['current_page'];
        if (cp != null) {
          currentPage = int.tryParse(cp.toString()) ?? page;
        }
      }

      return BookmarkedPeersModelResult(
        peers: list.map((p) => p.copyWith(isBookmarked: true)).toList(),
        total: total,
        currentPage: currentPage,
        lastPage: lastPage,
      );
    } catch (_) {
      return BookmarkedPeersModelResult(
        peers: [],
        total: 0,
        currentPage: page,
        lastPage: 1,
      );
    }
  }

  List<PeerModel> _extractPeerList(dynamic data) {
    if (data == null) return [];
    List? rawList;

    List? pickListFromMap(Map map) {
      const keys = ['data', 'items', 'members', 'peers', 'users', 'results', 'list'];
      for (final k in keys) {
        final v = map[k];
        if (v is List) return v;
      }
      return null;
    }

    if (data is Map) {
      final inner = data['data'];
      if (inner is List) {
        rawList = inner;
      } else if (inner is Map) {
        rawList = pickListFromMap(inner);
      }
      rawList ??= pickListFromMap(data);
    } else if (data is List) {
      rawList = data;
    }

    if (rawList == null) return [];

    final List<PeerModel> result = [];
    for (final item in rawList) {
      if (item is! Map) continue;
      try {
        final peer = PeerModel.fromJson(Map<String, dynamic>.from(item));
        if (peer.id.trim().isNotEmpty) {
          result.add(peer);
        }
      } catch (_) {
        // Skip malformed peer record instead of crashing the entire page
      }
    }
    return result;
  }

  List<PeerRequestModel> _extractRequestList(
    dynamic data, {
    bool isSent = false,
  }) {
    if (data == null) return [];
    List? rawList;
    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is List) {
        rawList = inner;
      } else if (inner is Map<String, dynamic>) {
        rawList = (inner['data'] ?? inner['items']) as List?;
      } else if (data['items'] is List) {
        rawList = data['items'] as List?;
      }
    } else if (data is List) {
      rawList = data;
    }

    if (rawList != null) {
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((e) => PeerRequestModel.fromJson(e, isSent: isSent))
          .where((r) => hasRealPeerName(r.peer.displayName))
          .toList();
    }
    return [];
  }

  List<GeoPeerModel> _extractGeoPeerList(dynamic data) {
    if (data == null) return [];
    List? rawList;
    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is List) {
        rawList = inner;
      } else if (inner is Map<String, dynamic>) {
        rawList = (inner['items'] ?? inner['data'] ?? inner['peers']) as List?;
      } else if (data['items'] is List) {
        rawList = data['items'] as List?;
      } else if (data['peers'] is List) {
        rawList = data['peers'] as List?;
      }
    } else if (data is List) {
      rawList = data;
    }

    if (rawList != null) {
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((e) => GeoPeerModel.fromJson(e))
          .where((g) => hasRealPeerName(g.peer.displayName))
          .toList();
    }
    return [];
  }

  @override
  Future<List<IntroducedPeerModel>> getMemberIntroducedPeers(
    String memberId,
  ) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.memberIntroducedPeers(memberId),
      );
      final raw = response.data;
      final data = raw is Map<String, dynamic> ? (raw['data'] ?? raw) : raw;

      List<dynamic> extractList(dynamic node) {
        if (node is List) return node;
        if (node is Map) {
          for (final key in const [
            'items',
            'introduced_peers',
            'introduced_users',
            'peers',
            'members',
            'users',
            'referrals',
            'results',
            'data',
          ]) {
            final val = node[key];
            if (val is List) return val;
            if (val is Map) {
              final inner = val['data'] ?? val['items'];
              if (inner is List) return inner;
            }
          }
        }
        return const [];
      }

      var items = extractList(data);
      if (items.isEmpty && raw is Map<String, dynamic>) {
        items = extractList(raw);
      }

      final parsed = items
          .whereType<Map>()
          .map((rawItem) {
            final map = Map<String, dynamic>.from(rawItem);
            final nested = map['peer'] ?? map['user'] ?? map['member'];
            if (nested is Map) {
              return IntroducedPeerModel.fromJson({
                ...map,
                ...Map<String, dynamic>.from(nested),
              });
            }
            return IntroducedPeerModel.fromJson(map);
          })
          .where((p) => hasRealPeerName(p.name))
          .toList();

      if (kDebugMode) {
        debugPrint(
          '[IntroducedPeers] GET /members/$memberId/introduced-peers '
          '-> status=${response.statusCode}, parsed=${parsed.length}, raw=$raw',
        );
      }
      return parsed;
    } catch (e) {
      debugPrint(
        '[IntroducedPeers] GET /members/$memberId/introduced-peers ERROR: $e',
      );
      return [];
    }
  }

  @override
  Future<bool> blockPeer(
    String peerId, {
    String reason = 'Spam messages',
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.blockPeer(peerId),
        data: {'reason': reason},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return data['success'] == true || data['status'] == true;
        }
        return true;
      }
    } catch (_) {
      try {
        final response = await _dio.post(
          '/blocked-users',
          data: {'user_id': peerId, 'reason': reason},
        );
        return response.statusCode == 200 || response.statusCode == 201;
      } catch (e) {
        rethrow;
      }
    }
    return false;
  }

  @override
  Future<bool> unblockPeer(String peerId) async {
    try {
      final response = await _dio.delete(ApiEndpoints.unblockPeer(peerId));
      if (response.statusCode == 200 || response.statusCode == 204) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return data['success'] == true || data['status'] == true;
        }
        return true;
      }
    } catch (_) {
      try {
        final response = await _dio.delete(ApiEndpoints.unblockUser(peerId));
        return response.statusCode == 200 || response.statusCode == 204;
      } catch (e) {
        rethrow;
      }
    }
    return false;
  }

  @override
  Future<List<Map<String, dynamic>>> getBlockedPeers() async {
    try {
      final response = await _dio.get(ApiEndpoints.blockedPeers);
      final data = response.data;
      List? raw;
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is Map<String, dynamic>) {
          raw =
              inner['items'] as List? ??
              inner['peers'] as List? ??
              inner['users'] as List?;
        } else if (inner is List) {
          raw = inner;
        } else {
          raw = data['items'] as List?;
        }
      } else if (data is List) {
        raw = data;
      }
      if (raw != null) {
        return raw.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {
      try {
        final response = await _dio.get(ApiEndpoints.blockedUsers);
        final data = response.data;
        List? raw;
        if (data is Map<String, dynamic>) {
          final inner = data['data'];
          if (inner is Map<String, dynamic>) {
            raw = inner['items'] as List? ?? inner['users'] as List?;
          } else if (inner is List) {
            raw = inner;
          }
        }
        if (raw != null) {
          return raw.whereType<Map<String, dynamic>>().toList();
        }
      } catch (_) {}
    }
    return [];
  }

  @override
  Future<bool> getPeerBlockStatus(String peerId) async {
    try {
      final response = await _dio.get(ApiEndpoints.peerBlockStatus(peerId));
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final inner = data['data'] ?? data;
        if (inner is Map<String, dynamic>) {
          return inner['is_blocked_by_me'] == true ||
              inner['cannot_interact'] == true ||
              inner['is_blocked'] == true ||
              inner['blocked'] == true;
        }
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<List<BadgeDetailModel>> getPeerBadges(String peerId) async {
    // 1. Try GET /peers/{peerId}/badges
    try {
      final response = await _dio.get(
        ApiEndpoints.peerBadges(peerId),
      );
      final list = _extractBadgeList(response.data);
      if (list.isNotEmpty) return list;
    } catch (_) {}

    // 2. Fallback: try GET /members/{peerId}/badges
    try {
      final response = await _dio.get(
        ApiEndpoints.memberBadges(peerId),
      );
      final list = _extractBadgeList(response.data);
      if (list.isNotEmpty) return list;
    } catch (_) {}

    // 3. Fallback: try GET /users/{peerId}/milestone/latest if backend returns badges there
    try {
      final response = await _dio.get(
        ApiEndpoints.latestMilestone(peerId),
      );
      final dynamic raw = response.data;
      final Map<String, dynamic>? data = (raw is Map<String, dynamic>)
          ? (raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw)
          : null;
      if (data != null && data['badges'] != null) {
        final latest = LatestMilestoneModel.fromJson(data);
        final all = [
          ...latest.lifeImpactBadges,
          ...latest.coinsBadges,
          ...latest.memberIntroBadges,
        ].where((b) => b.status.toLowerCase() == 'earned').toList();
        if (all.isNotEmpty) return all;
      }
    } catch (_) {}

    return [];
  }

  List<BadgeDetailModel> _extractBadgeList(dynamic responseData) {
    if (responseData == null) return [];
    dynamic raw = responseData;
    if (raw is Map<String, dynamic>) {
      if (raw['data'] != null) {
        raw = raw['data'];
      }
    }
    List<dynamic> items = [];
    if (raw is Map<String, dynamic>) {
      if (raw['badges'] is List) {
        items = raw['badges'] as List;
      } else if (raw['items'] is List) {
        items = raw['items'] as List;
      } else if (raw['list'] is List) {
        items = raw['list'] as List;
      }
    } else if (raw is List) {
      items = raw;
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => BadgeDetailModel.fromJson(e))
        .toList();
  }

  @override
  Future<String?> getPeerNote(String peerId) async {
    final cleanId = peerId.trim();
    if (cleanId.isEmpty) return null;
    try {
      final response = await _dio.get(ApiEndpoints.peerNote(cleanId));
      final raw = response.data;
      if (raw is Map) {
        final data = raw['data'];
        if (data is Map) {
          final v = data['note'] ?? data['notes'] ?? data['content'];
          if (v != null) return v.toString();
        }
        final top = raw['note'] ?? raw['notes'] ?? raw['content'];
        if (top != null) return top.toString();
        if (raw.containsKey('data') && data == null) return '';
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> savePeerNote(String peerId, String note) async {
    final cleanId = peerId.trim();
    if (cleanId.isEmpty) return;
    final cleanNote = note.trim();
    final body = <String, dynamic>{
      'note': cleanNote,
      'notes': cleanNote,
    };
    try {
      await _dio.put(ApiEndpoints.peerNote(cleanId), data: body);
    } on DioException catch (e) {
      if (e.response?.statusCode == 405) {
        await _dio.post(ApiEndpoints.peerNote(cleanId), data: body);
        return;
      }
      rethrow;
    }
  }
}

