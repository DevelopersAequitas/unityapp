import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/services/members_cache_service.dart';

class ConnectionService {
  final ApiService _apiService = ApiService();

  /// Get all members
  Future<List<MemberListItem>> getAllMembers({
    int page = 1,
    int limit = 15,
  }) async {
    try {
      final response = await _apiService.get(
        '/members/limited?page=$page&per_page=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        // Incremental caching logic using SQLite DatabaseSer
        // vice
        const cacheKey = 'peers_discovery_cache_v2';

        debugPrint(
          '\x1B[33m[DEBUG] ConnectionService: Loaded ${items.length} members from API (Page: $page)\x1B[0m',
        );

        if (page == 1) {
          await DatabaseService.instance.set(cacheKey, response.body);
          // Also save in SharedPreferences backup for fallback
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(cacheKey, response.body);
          } catch (_) {}
        } else {
          var cached = await DatabaseService.instance.get(cacheKey);
          if (cached == null) {
            try {
              final prefs = await SharedPreferences.getInstance();
              final cachedStr = prefs.getString(cacheKey);
              if (cachedStr != null) cached = jsonDecode(cachedStr);
            } catch (_) {}
          }
          if (cached != null) {
            final cachedItems = _extractItems(cached);
            // Merge new items
            final newItems = [...cachedItems, ...items];
            final mergedData = {
              'data': {'items': newItems},
            };
            await DatabaseService.instance.set(cacheKey, mergedData);
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(cacheKey, jsonEncode(mergedData));
            } catch (_) {}
          }
        }

        final members = items.map((item) {
          if (item is Map<String, dynamic>) {
            try {
              return MemberListItem.fromJson(item);
            } catch (e) {
              return MemberListItem(
                id: item['id']?.toString() ?? '',
                displayName:
                    item['display_name']?.toString() ??
                    '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                        .trim(),
                companyName: item['company_name']?.toString(),
                city: item['city'] is Map
                    ? item['city']['name']?.toString()
                    : item['city']?.toString(),
                profilePhotoUrl: item['profile_photo_url']?.toString(),
                medalRank:
                    item['medal_rank']?.toString() ??
                    item['rank']?.toString() ??
                    item['medalRank']?.toString(),
              );
            }
          }
          throw Exception('Invalid item format: item is not a Map');
        }).toList();

        return members;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(
          'Failed to load members: ${response.statusCode} - $errorMsg',
        );
      }
    } catch (e) {
      if (page == 1) {
        try {
          var cached = await DatabaseService.instance.get(
            'peers_discovery_cache_v2',
          );
          if (cached == null) {
            final prefs = await SharedPreferences.getInstance();
            final cachedStr = prefs.getString('peers_discovery_cache_v2');
            if (cachedStr != null) cached = jsonDecode(cachedStr);
          }
          if (cached != null) {
            List<dynamic> items = _extractItems(cached);
            return items.map((item) {
              if (item is Map<String, dynamic>) {
                try {
                  return MemberListItem.fromJson(item);
                } catch (_) {
                  return MemberListItem(
                    id: item['id']?.toString() ?? '',
                    displayName:
                        item['display_name']?.toString() ??
                        '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                            .trim(),
                  );
                }
              }
              throw Exception('Invalid item format: item is not a Map');
            }).toList();
          }
        } catch (_) {}
      }
      throw Exception('Error loading members: $e');
    }
  }

  /// Search members
  Future<List<MemberListItem>> searchMembers(String query) async {
    try {
      // 1. Search local pre-warmed cache (contains up to 1000 members)
      final localQuery = query.toLowerCase();
      final localResults = MembersCacheService.instance.cachedMembers.where((m) {
        final name = (m['display_name'] ?? '').toString().toLowerCase();
        final company = (m['company_name'] ?? '').toString().toLowerCase();
        final city = (m['city'] is Map 
            ? m['city']['name']?.toString() ?? '' 
            : m['city']?.toString() ?? '').toLowerCase();
        final designation = (m['designation'] ?? '').toString().toLowerCase();
        return name.contains(localQuery) || 
               company.contains(localQuery) || 
               city.contains(localQuery) || 
               designation.contains(localQuery);
      }).map((m) {
        try {
          return MemberListItem.fromJson(m);
        } catch (_) {
          return MemberListItem(
            id: m['id']?.toString() ?? '',
            displayName: m['display_name']?.toString() ?? '',
            companyName: m['company_name']?.toString(),
            city: m['city'] is Map
                ? m['city']['name']?.toString()
                : m['city']?.toString(),
            profilePhotoUrl: m['profile_photo_url']?.toString(),
            designation: m['designation']?.toString(),
            medalRank: m['medal_rank']?.toString() ?? m['rank']?.toString() ?? m['medalRank']?.toString(),
          );
        }
      }).toList();

      // 2. Fetch remote search results from API
      final encodedQuery = Uri.encodeComponent(query);
      final response = await _apiService.get(
        '/members/limited?search=$encodedQuery&per_page=100',
        requiresAuth: true,
      );

      List<MemberListItem> remoteResults = [];
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        remoteResults = items.map((item) {
          if (item is Map<String, dynamic>) {
            try {
              return MemberListItem.fromJson(item);
            } catch (e) {
              return MemberListItem(
                id: item['id']?.toString() ?? '',
                displayName:
                    item['display_name']?.toString() ??
                    '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                        .trim(),
                companyName: item['company_name']?.toString(),
                city: item['city'] is Map
                    ? item['city']['name']?.toString()
                    : item['city']?.toString(),
                profilePhotoUrl: item['profile_photo_url']?.toString(),
                designation: item['designation']?.toString(),
                medalRank:
                    item['medal_rank']?.toString() ??
                    item['rank']?.toString() ??
                    item['medalRank']?.toString(),
              );
            }
          }
          throw Exception('Invalid item format: item is not a Map');
        }).toList();
      }

      // Merge local and remote results, avoiding duplicates
      final Map<String, MemberListItem> merged = {};
      for (final m in localResults) {
        merged[m.id] = m;
      }
      for (final m in remoteResults) {
        merged[m.id] = m;
      }
      return merged.values.toList();
    } catch (e) {
      debugPrint('Error searching members: $e');
      return [];
    }
  }

  /// Get cached members
  Future<List<MemberListItem>> getCachedMembers() async {
    try {
      const cacheKey = 'peers_discovery_cache_v2';
      var cached = await DatabaseService.instance.get(cacheKey);
      if (cached == null) {
        final prefs = await SharedPreferences.getInstance();
        final cachedStr = prefs.getString(cacheKey);
        if (cachedStr != null) cached = jsonDecode(cachedStr);
      }
      if (cached != null) {
        List<dynamic> items = _extractItems(cached);
        debugPrint(
          '\x1B[33m[DEBUG] ConnectionService: Retrieved ${items.length} members from cache\x1B[0m',
        );
        return items
            .map((item) {
              if (item is Map<String, dynamic>) {
                try {
                  return MemberListItem.fromJson(item);
                } catch (_) {
                  return MemberListItem(
                    id: item['id']?.toString() ?? '',
                    displayName:
                        item['display_name']?.toString() ??
                        '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                            .trim(),
                  );
                }
              }
              return null;
            })
            .whereType<MemberListItem>()
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Get single member details
  Future<MemberDetail> getMemberDetail(String memberId) async {
    try {
      final response = await _apiService.get(
        '/members/$memberId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          final payload = data['data'];
          if (payload is Map<String, dynamic>) {
            return MemberDetail.fromJson(payload);
          } else if (payload is List && payload.isNotEmpty) {
            final first = payload.first;
            if (first is Map<String, dynamic>) {
              return MemberDetail.fromJson(first);
            }
          }
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception('Failed to load member: ${response.statusCode}');
      }
    } catch (e) {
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

        return items.map((item) {
          if (item is Map<String, dynamic>) {
            return ConnectionRequest.fromJson(item);
          }
          throw Exception('Invalid item format: ${item.runtimeType}');
        }).toList();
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
          if (item is Map<String, dynamic>) {
            try {
              final userData = item['user'];

              if (userData == null || userData is! Map<String, dynamic>) {
                throw Exception('Invalid user data format');
              }

              final id = userData['id']?.toString() ?? '';
              String displayName =
                  userData['display_name']?.toString() ??
                  '${userData['first_name'] ?? ''} ${userData['last_name'] ?? ''}'
                      .trim();
              if (displayName.isEmpty) {
                displayName = 'Unknown User';
              }

              final profilePhotoUrl = userData['profile_photo_url']?.toString();
              final companyName = userData['company_name']?.toString();

              String? city;
              if (userData['city'] != null) {
                if (userData['city'] is String) {
                  city = userData['city'] as String;
                } else if (userData['city'] is Map &&
                    userData['city']['name'] != null) {
                  city = userData['city']['name'].toString();
                }
              }

              final medalRank =
                  userData['medal_rank']?.toString() ??
                  userData['rank']?.toString() ??
                  userData['medalRank']?.toString();

              int? lifeImpactedCount;
              if (userData['life_impacted_count'] != null) {
                if (userData['life_impacted_count'] is num) {
                  lifeImpactedCount = (userData['life_impacted_count'] as num)
                      .toInt();
                } else {
                  lifeImpactedCount = int.tryParse(
                    userData['life_impacted_count'].toString(),
                  );
                }
              }

              return MemberListItem(
                id: id,
                displayName: displayName,
                companyName: companyName,
                city: city,
                profilePhotoUrl: profilePhotoUrl,
                medalRank: medalRank,
                lifeImpactedCount: lifeImpactedCount,
              );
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
  if (data is Map<String, dynamic>) {
    if (data.containsKey('data') && data['data'] is Map) {
      final dataMap = data['data'] as Map<String, dynamic>;
      if (dataMap.containsKey('items') && dataMap['items'] is List) {
        return dataMap['items'] as List<dynamic>;
      }
      if (dataMap.containsKey('data') && dataMap['data'] is List) {
        return dataMap['data'] as List<dynamic>;
      }
    }
    if (data.containsKey('items') && data['items'] is List) {
      return data['items'] as List<dynamic>;
    }
    if (data.containsKey('data') && data['data'] is List) {
      return data['data'] as List<dynamic>;
    }
    if (data.containsKey('members') && data['members'] is List) {
      return data['members'] as List<dynamic>;
    }
    if (data.containsKey('connections') && data['connections'] is List) {
      return data['connections'] as List<dynamic>;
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
              (u['profile_match'] ?? json['profile_match']) as Map<String, dynamic>,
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
      requesterMap = json['requester'] as Map<String, dynamic>;
    } else if (json['sender'] is Map) {
      requesterMap = json['sender'] as Map<String, dynamic>;
    } else if (json['user'] is Map) {
      requesterMap = json['user'] as Map<String, dynamic>;
    } else if (json['from_user'] is Map) {
      requesterMap = json['from_user'] as Map<String, dynamic>;
    } else if (json['member'] is Map) {
      requesterMap = json['member'] as Map<String, dynamic>;
    } else {
      requesterMap = json;
    }

    Map<String, dynamic> addresseeMap = {};
    if (json['addressee'] is Map) {
      addresseeMap = json['addressee'] as Map<String, dynamic>;
    } else if (json['receiver'] is Map) {
      addresseeMap = json['receiver'] as Map<String, dynamic>;
    } else if (json['to_user'] is Map) {
      addresseeMap = json['to_user'] as Map<String, dynamic>;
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
