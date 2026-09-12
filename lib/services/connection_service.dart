import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/services/members_cache_service.dart';

class PaginatedMembersResult {
  final List<MemberListItem> members;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool hasMore;

  PaginatedMembersResult({
    required this.members,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.hasMore,
  });
}

class ConnectionService {
  final ApiService _apiService = ApiService();

  /// Get members with full pagination metadata support
  Future<PaginatedMembersResult> getMembersPaginated({
    int page = 1,
    int limit = 15,
    String? search,
  }) async {
    try {
      String url = '/members/limited?page=$page&per_page=$limit';
      if (search != null && search.trim().isNotEmpty) {
        url += '&search=${Uri.encodeComponent(search.trim())}';
      }

      final response = await _apiService.get(
        url,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final List<dynamic> items = _extractItems(data);

        int currentPage = page;
        int lastPage = page;
        int total = items.length;
        bool hasMore = false;

        if (data is Map) {
          if (data['meta'] is Map) {
            final meta = data['meta'] as Map;
            currentPage = meta['current_page'] is num ? (meta['current_page'] as num).toInt() : page;
            lastPage = meta['last_page'] is num ? (meta['last_page'] as num).toInt() : page;
            total = meta['total'] is num ? (meta['total'] as num).toInt() : items.length;
            hasMore = currentPage < lastPage;
          } else if (data['links'] is Map) {
            hasMore = data['links']['next'] != null;
          } else {
            hasMore = items.length >= limit;
          }

          if (data['total'] is num) {
            total = (data['total'] as num).toInt();
          } else if (data['total_users'] is num) {
            total = (data['total_users'] as num).toInt();
          }
        }

        debugPrint(
          '\x1B[33m[DEBUG] ConnectionService: Loaded ${items.length} members from API (Page: $currentPage/$lastPage, Total: $total, HasMore: $hasMore)\x1B[0m',
        );

        final members = items.map((item) {
          if (item is Map<String, dynamic> || item is Map) {
            final map = Map<String, dynamic>.from(item as Map);
            try {
              return MemberListItem.fromJson(map);
            } catch (e) {
              return MemberListItem(
                id: map['id']?.toString() ?? '',
                displayName:
                    map['name']?.toString() ??
                    map['display_name']?.toString() ??
                    '${map['first_name'] ?? ''} ${map['last_name'] ?? ''}'
                        .trim(),
                companyName: map['company_name']?.toString() ?? map['company']?.toString(),
                city: map['city'] is Map
                    ? map['city']['name']?.toString()
                    : map['city']?.toString(),
                profilePhotoUrl: map['profile_photo_image']?.toString() ?? map['profile_photo_url']?.toString(),
                designation: map['designation']?.toString() ?? map['position']?.toString(),
                category: map['level4_category']?.toString() ?? map['category']?.toString(),
                lifeImpactedCount: int.tryParse(map['life_impacted_count']?.toString() ?? ''),
                isVerified: map['is_verified'] == true || map['is_verified_peer'] == true,
                isBookmark: map['is_bookmark'] == true || map['is_bookmarked'] == true,
                medalRank:
                    map['medal_rank']?.toString() ??
                    map['rank']?.toString() ??
                    map['medalRank']?.toString(),
              );
            }
          }
          return null;
        }).whereType<MemberListItem>().toList();

        return PaginatedMembersResult(
          members: members,
          currentPage: currentPage,
          lastPage: lastPage,
          total: total,
          hasMore: hasMore,
        );
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(
          'Failed to load members: ${response.statusCode} - $errorMsg',
        );
      }
    } catch (e) {
      debugPrint('[ConnectionService] getMembersPaginated error: $e');
      final cached = await getCachedMembers();
      return PaginatedMembersResult(
        members: cached,
        currentPage: 1,
        lastPage: 1,
        total: cached.length,
        hasMore: false,
      );
    }
  }

  /// Get all members
  Future<List<MemberListItem>> getAllMembers({
    int page = 1,
    int limit = 15,
  }) async {
    final result = await getMembersPaginated(page: page, limit: limit);
    return result.members;
  }
                    
  /// Search members directly from API without caching
  Future<List<MemberListItem>> searchMembers(String query) async {
    try {
      final localQuery = query.toLowerCase().trim();
      if (localQuery.isEmpty) return [];

      final allMembers = <MemberListItem>[];
      final page1 = await getMembersPaginated(page: 1, limit: 50, search: query.trim());
      allMembers.addAll(page1.members);

      if (page1.hasMore && page1.lastPage > 1) {
        final remainingFutures = <Future<PaginatedMembersResult>>[];
        for (int p = 2; p <= page1.lastPage; p++) {
          remainingFutures.add(getMembersPaginated(page: p, limit: 100));
        }
        final results = await Future.wait(remainingFutures);
        for (final r in results) {
          allMembers.addAll(r.members);
        }
      }

      final matches = allMembers.where((m) {
        final name = m.displayName.toLowerCase();
        final company = (m.companyName ?? '').toLowerCase();
        final city = (m.city ?? '').toLowerCase();
        final designation = (m.designation ?? '').toLowerCase();
        final category = (m.category ?? '').toLowerCase();
        return name.contains(localQuery) ||
               company.contains(localQuery) ||
               city.contains(localQuery) ||
               designation.contains(localQuery) ||
               category.contains(localQuery);
      }).toList();

      return matches;
    } catch (e) {
      debugPrint('Error searching members: $e');
      return [];
    }
  }

  /// Get cached members
  Future<List<MemberListItem>> getCachedMembers() async {
    try {
      final cached = MembersCacheService.instance.cachedMembers;
      if (cached.isNotEmpty) {
        return cached.map((m) {
          try {
            return MemberListItem.fromJson(m);
          } catch (_) {
            return null;
          }
        }).whereType<MemberListItem>().toList();
      }
    } catch (_) {}
    return [];
  }

  static final Map<String, MemberDetail> _memberDetailCache = {};

  static MemberDetail? getCachedMemberDetail(String memberId) =>
      _memberDetailCache[memberId];

  static void cacheMemberDetail(String memberId, MemberDetail detail) {
    _memberDetailCache[memberId] = detail;
  }

  /// Get single member details with cache support
  Future<MemberDetail> getMemberDetail(String memberId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _memberDetailCache.containsKey(memberId)) {
      return _memberDetailCache[memberId]!;
    }
    try {
      final response = await _apiService.get(
        '/members/$memberId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('DEBUG [/members/$memberId] RAW RESPONSE: ${response.body}');
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          final payload = data['data'];
          if (payload is Map<String, dynamic>) {
            final detail = MemberDetail.fromJson(payload);
            _memberDetailCache[memberId] = detail;
            return detail;
          } else if (payload is List && payload.isNotEmpty) {
            final first = payload.first;
            if (first is Map<String, dynamic>) {
              final detail = MemberDetail.fromJson(first);
              _memberDetailCache[memberId] = detail;
              return detail;
            }
          }
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception('Failed to load member: ${response.statusCode}');
      }
    } catch (e) {
      if (_memberDetailCache.containsKey(memberId)) {
        return _memberDetailCache[memberId]!;
      }
      throw Exception('Error loading member: $e');
    }
  }

  /// Toggle bookmark status of a member
  Future<Map<String, dynamic>> toggleBookmark(String memberId, bool isBookmarked) async {
    try {
      final response = isBookmarked
          ? await _apiService.delete('/members/$memberId/bookmark', requiresAuth: true)
          : await _apiService.post('/members/$memberId/bookmark', body: {}, requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? (isBookmarked ? 'Member unbookmarked successfully.' : 'Member bookmarked successfully.'),
        };
      }
      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  /// Send connection request
  Future<ConnectionResponse> sendConnectionRequest(String memberId) async {
    try {
      final response = await _apiService.post(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          final payload = data['data'];
          if (payload is Map<String, dynamic>) {
            return ConnectionResponse.fromJson(payload);
          } else if (payload is List && payload.isNotEmpty) {
            final first = payload.first;
            if (first is Map<String, dynamic>) {
              return ConnectionResponse.fromJson(first);
            }
          }
        }
        throw Exception('Invalid response format');
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error sending connection request: $e');
    }
  }

  /// Get connection requests (requests received by current user)
  Future<List<ConnectionRequest>> getConnectionRequests() async {
    try {
      final response = await _apiService.get(
        '/me/connection-requests',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = [];

        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            if (data['data'] is List) {
              items = data['data'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('items')) {
              items = data['data']['items'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('data')) {
              final nestedData = data['data']['data'];
              if (nestedData is List) {
                items = nestedData;
              }
            }
          } else if (data.containsKey('items')) {
            items = data['items'] as List<dynamic>;
          }
        } else if (data is List) {
          items = data;
        }

        final List<ConnectionRequest> result = [];
        for (final item in items) {
          if (item is Map) {
            try {
              result.add(ConnectionRequest.fromJson(Map<String, dynamic>.from(item)));
            } catch (e) {
              debugPrint('[ConnectionService] Error parsing connection request: $e');
            }
          }
        }
        return result;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception('Failed to load connection requests: $errorMsg');
      }
    } catch (e) {
      throw Exception('Error loading connection requests: $e');
    }
  }

  /// Accept connection request
  Future<ConnectionResponse> acceptConnectionRequest(String requesterId) async {
    try {
      final response = await _apiService.post(
        '/members/$requesterId/connections/accept',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return ConnectionResponse.fromJson(
            data['data'] as Map<String, dynamic>,
          );
        }
        throw Exception('Invalid response format');
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error accepting connection request: $e');
    }
  }

  /// Delete/Remove connection
  Future<void> deleteConnection(String memberId) async {
    try {
      final response = await _apiService.delete(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error deleting connection: $e');
    }
  }

  /// Cancel connection request using request ID
  Future<void> cancelConnectionRequest(String requestId) async {
    try {
      final response = await _apiService.delete(
        '/connections/sent/$requestId',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error cancelling connection request: $e');
    }
  }

  /// Cancel connection request using member ID (legacy method)
  Future<void> cancelConnectionRequestByMemberId(String memberId) async {
    try {
      final response = await _apiService.delete(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error cancelling connection request: $e');
    }
  }

  /// Get my connections (list of connected members)
  Future<List<MemberListItem>> getMyConnections({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/connections?page=$page&per_page=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (page == 1) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cached_my_connections', response.body);
        }

        final data = jsonDecode(response.body);
        List<dynamic> items = [];

        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            if (data['data'] is Map && data['data'].containsKey('items')) {
              items = data['data']['items'] as List<dynamic>;
            } else if (data['data'] is List) {
              items = data['data'] as List<dynamic>;
            }
          } else if (data.containsKey('items')) {
            items = data['items'] as List<dynamic>;
          }
        } else if (data is List) {
          items = data;
        }

        return items.map((item) {
          if (item is Map<String, dynamic> || item is Map) {
            try {
              final mapItem = Map<String, dynamic>.from(item as Map);
              final userData = mapItem['user'];
              if (userData is Map) {
                return MemberListItem.fromJson(Map<String, dynamic>.from(userData));
              }
              return MemberListItem.fromJson(mapItem);
            } catch (e) {
              rethrow;
            }
          }
          throw Exception('Invalid item format: item is not a Map');
        }).toList();
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(
          'Failed to load connections: ${response.statusCode} - $errorMsg',
        );
      }
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Error loading connections: $e');
    }
  }

  /// Get mutual connections for a peer
  Future<Map<String, dynamic>> getMutualConnections(String peerId) async {
    try {
      final response = await _apiService.get(
        '/network/mutual-connections/$peerId',
        requiresAuth: true,
      );

      debugPrint('Mutual connections response: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data;
        }
      }
      return {
        'success': false,
        'message': 'Failed to load mutual connections.',
      };
    } catch (e) {
      debugPrint('Error getting mutual connections: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Get peer birthdays
  Future<Map<String, dynamic>> getPeerBirthdays({
    int period = 30,
    int perPage = 100,
  }) async {
    try {
      final response = await _apiService.get(
        '/peers/birthdays?period=$period&per_page=$perPage',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return data;
        }
        return {
          'success': true,
          'data': data,
        };
      }
      return {
        'success': false,
        'message': 'Failed to load birthdays: ${response.statusCode}',
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  /// Get peer anniversaries
  Future<Map<String, dynamic>> getPeerAnniversaries({
    int period = 30,
    int perPage = 100,
  }) async {
    try {
      final response = await _apiService.get(
        '/peers/anniversaries?period=$period&per_page=$perPage',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return data;
        }
        return {
          'success': true,
          'data': data,
        };
      }
      return {
        'success': false,
        'message': 'Failed to load anniversaries: ${response.statusCode}',
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }
}

List<dynamic> _extractItems(dynamic data) {
  if (data is Map) {
    final map = Map<String, dynamic>.from(data);
    if (map.containsKey('data')) {
      final inner = map['data'];
      if (inner is List) {
        return inner;
      } else if (inner is Map) {
        final innerMap = Map<String, dynamic>.from(inner);
        if (innerMap.containsKey('items') && innerMap['items'] is List) {
          return innerMap['items'] as List<dynamic>;
        }
        if (innerMap.containsKey('data') && innerMap['data'] is List) {
          return innerMap['data'] as List<dynamic>;
        }
        if (innerMap.containsKey('members') && innerMap['members'] is List) {
          return innerMap['members'] as List<dynamic>;
        }
        if (innerMap.containsKey('users') && innerMap['users'] is List) {
          return innerMap['users'] as List<dynamic>;
        }
      }
    }
    if (map.containsKey('items') && map['items'] is List) {
      return map['items'] as List<dynamic>;
    }
    if (map.containsKey('members') && map['members'] is List) {
      return map['members'] as List<dynamic>;
    }
    if (map.containsKey('users') && map['users'] is List) {
      return map['users'] as List<dynamic>;
    }
    if (map.containsKey('connections') && map['connections'] is List) {
      return map['connections'] as List<dynamic>;
    }
  } else if (data is List) {
    return data;
  }
  return [];
}

class ConnectionResponse {
  final String? id;
  final bool isApproved;
  final DateTime? approvedAt;
  final DateTime? createdAt;
  final ConnectionUser? requester;
  final ConnectionUser? addressee;

  ConnectionResponse({
    this.id,
    required this.isApproved,
    this.approvedAt,
    this.createdAt,
    this.requester,
    this.addressee,
  });

  factory ConnectionResponse.fromJson(Map<String, dynamic> json) {
    return ConnectionResponse(
      id: json['id']?.toString(),
      isApproved: json['is_approved'] as bool? ?? false,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      requester: json['requester'] != null
          ? ConnectionUser.fromJson(json['requester'] as Map<String, dynamic>)
          : null,
      addressee: json['addressee'] != null
          ? ConnectionUser.fromJson(json['addressee'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ConnectionUser {
  final String id;
  final String displayName;
  final String firstName;
  final String lastName;
  final String? profilePhotoUrl;
  final String? companyName;
  final String? city;
  final String? medalRank;
  final ProfileMatchModel? profileMatch;
  final String? designation;
  final String? category;
  final int? lifeImpactedCount;
  final bool isVerified;

  ConnectionUser({
    required this.id,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    this.profilePhotoUrl,
    this.companyName,
    this.city,
    this.medalRank,
    this.profileMatch,
    this.designation,
    this.category,
    this.lifeImpactedCount,
    this.isVerified = false,
  });

  factory ConnectionUser.fromJson(Map<String, dynamic> json) {
    final u = (json['user'] is Map)
        ? json['user'] as Map<String, dynamic>
        : ((json['member'] is Map)
            ? json['member'] as Map<String, dynamic>
            : ((json['profile'] is Map)
                ? json['profile'] as Map<String, dynamic>
                : json));

    String? categoryStr;
    final cats = u['categories'] ?? json['categories'];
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
      if (segments.isNotEmpty) categoryStr = segments.join(' > ');
    }
    categoryStr ??= u['category']?.toString() ??
        u['business_type']?.toString() ??
        u['business_sub_category']?.toString() ??
        u['industry']?.toString() ??
        json['category']?.toString() ??
        json['business_type']?.toString();

    int? lifeImpact;
    final rawImpact = u['life_impacted_count'] ??
        u['total_life_impact'] ??
        u['lifeImpactedCount'] ??
        json['life_impacted_count'] ??
        json['total_life_impact'] ??
        json['lifeImpactedCount'];
    if (rawImpact != null) {
      if (rawImpact is num) {
        lifeImpact = rawImpact.toInt();
      } else {
        lifeImpact = int.tryParse(rawImpact.toString());
      }
    }

    final rawCity = u['city'] ?? u['city_name'] ?? json['city'] ?? json['city_name'];
    final isVerified = u['is_verified'] == true ||
        u['is_verified_peer'] == true ||
        json['is_verified'] == true ||
        json['is_verified_peer'] == true;

    return ConnectionUser(
      id: u['id']?.toString() ?? json['id']?.toString() ?? '',
      displayName: u['display_name']?.toString() ??
          u['name']?.toString() ??
          u['full_name']?.toString() ??
          json['display_name']?.toString() ??
          json['name']?.toString() ??
          '',
      firstName: u['first_name']?.toString() ?? json['first_name']?.toString() ?? '',
      lastName: u['last_name']?.toString() ?? json['last_name']?.toString() ?? '',
      profilePhotoUrl: u['profile_photo_url']?.toString() ??
          u['profile_photo_image']?.toString() ??
          u['profile_photo']?.toString() ??
          u['avatar']?.toString() ??
          json['profile_photo_url']?.toString() ??
          json['avatar']?.toString(),
      companyName: u['company_name']?.toString() ??
          u['company']?.toString() ??
          u['business_name']?.toString() ??
          json['company_name']?.toString() ??
          json['company']?.toString(),
      city: rawCity is Map
          ? (rawCity['name']?.toString() ?? rawCity['city_name']?.toString())
          : rawCity?.toString(),
      medalRank: u['medal_rank']?.toString() ??
          u['rank']?.toString() ??
          u['medalRank']?.toString() ??
          json['medal_rank']?.toString(),
      profileMatch: (u['profile_match'] != null || json['profile_match'] != null)
          ? ProfileMatchModel.fromJson(
              Map<String, dynamic>.from(
                (u['profile_match'] ?? json['profile_match']) as Map,
              ),
            )
          : null,
      designation: u['designation']?.toString() ??
          u['position']?.toString() ??
          u['professional_summary']?.toString() ??
          json['designation']?.toString() ??
          json['position']?.toString(),
      category: categoryStr,
      lifeImpactedCount: lifeImpact,
      isVerified: isVerified,
    );
  }
}

class ConnectionRequest {
  final String id;
  final bool isApproved;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final ConnectionUser requester;
  final ConnectionUser addressee;
  final ProfileMatchModel? profileMatch;

  ConnectionRequest({
    required this.id,
    required this.isApproved,
    this.approvedAt,
    required this.createdAt,
    required this.requester,
    required this.addressee,
    this.profileMatch,
  });

  factory ConnectionRequest.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> requesterMap = {};
    if (json['requester'] is Map) {
      requesterMap = Map<String, dynamic>.from(json['requester'] as Map);
    } else if (json['sender'] is Map) {
      requesterMap = Map<String, dynamic>.from(json['sender'] as Map);
    } else if (json['user'] is Map) {
      requesterMap = Map<String, dynamic>.from(json['user'] as Map);
    } else if (json['from_user'] is Map) {
      requesterMap = Map<String, dynamic>.from(json['from_user'] as Map);
    } else if (json['member'] is Map) {
      requesterMap = Map<String, dynamic>.from(json['member'] as Map);
    } else {
      requesterMap = json;
    }

    Map<String, dynamic> addresseeMap = {};
    if (json['addressee'] is Map) {
      addresseeMap = Map<String, dynamic>.from(json['addressee'] as Map);
    } else if (json['receiver'] is Map) {
      addresseeMap = Map<String, dynamic>.from(json['receiver'] as Map);
    } else if (json['to_user'] is Map) {
      addresseeMap = Map<String, dynamic>.from(json['to_user'] as Map);
    } else {
      addresseeMap = json;
    }

    return ConnectionRequest(
      id: json['id']?.toString() ?? '',
      isApproved: json['is_approved'] as bool? ?? false,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
      requester: ConnectionUser.fromJson(requesterMap),
      addressee: ConnectionUser.fromJson(addresseeMap),
      profileMatch: json['profile_match'] != null
          ? ProfileMatchModel.fromJson(
              json['profile_match'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
