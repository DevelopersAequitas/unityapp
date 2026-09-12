import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import '../models/circle_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';

/// Service responsible for fetching Circle data for both the Home screen
/// "circle features" row and the full Circles feed.
///
/// It tries to load data from the backend first and gracefully falls back
/// to a small set of sample circles so the UI still looks complete in
/// development or if the API is not yet available.
class CircleService {
  final ApiService _apiService;

  CircleService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// Fetches the full circles directory (all pages).
  ///
  /// GET `/circles?page=N&per_page=100`
  ///
  /// If the backend doesn't provide pagination metadata, this falls back
  /// to returning just the first page.
  Future<List<CircleModel>> fetchAllCircles() async {
    const int perPage = 100;
    final List<CircleModel> all = [];

    int page = 1;
    int? lastPage;

    try {
      while (lastPage == null || page <= lastPage) {
        final response = await _apiService.get(
          '/circles?page=$page&per_page=$perPage',
          requiresAuth: true,
        );

        if (response.statusCode != 200 && response.statusCode != 201) break;
        final dynamic decoded = jsonDecode(response.body);
        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        final dynamic itemsDynamic = root is Map<String, dynamic>
            ? root['items']
            : root;
        final List<dynamic> items =
            (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

        final circles = items
            .whereType<Map<String, dynamic>>()
            .map(_mapCircleFromJsonSafe)
            .where((c) => c != null)
            .cast<CircleModel>()
            .toList(growable: false);

        if (circles.isEmpty) break;
        all.addAll(circles);

        // Try to read pagination metadata if present.
        if (root is Map<String, dynamic>) {
          final pagination = root['pagination'];
          if (pagination is Map<String, dynamic>) {
            final current = _parseInt(
              pagination['current_page'] ?? pagination['page'],
            );
            lastPage = _parseInt(
              pagination['last_page'] ?? pagination['total_pages'],
            );
            final nextUrl = (pagination['next_page_url'] ?? pagination['next'])
                .toString();

            if (lastPage != null) {
              page = (current ?? page) + 1;
              continue;
            }

            // If last_page isn't present but next_page_url is, keep going.
            if (nextUrl.isNotEmpty && nextUrl.toLowerCase() != 'null') {
              page += 1;
              continue;
            }
          }
        }

        // No pagination metadata: stop after first page.
        break;
      }
    } catch (_) {
      // Ignore and fall back below.
    }

    if (all.isNotEmpty) return all;
    return _sampleCircles;
  }

  /// Fetch circles the current user has joined.
  ///
  /// GET `/my-circles`
  ///
  /// Expected payload:
  /// {
  ///   "success": true,
  ///   "data": { "items": [ { "circle": { ... } } ] }
  /// }
  ///
  /// Returns the list of circles from `items[].circle`.
  Future<List<CircleModel>> fetchMyCircles() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.joinedCircles,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic dataList = decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (dataList is List) {
          final List<Future<Map<String, dynamic>?>> futures = [];
          for (final item in dataList) {
            if (item is! Map<String, dynamic>) continue;
            final circleId = item['circle_id']?.toString();
            if (circleId != null && circleId.isNotEmpty) {
              futures.add(() async {
                try {
                  final detailResponse = await _apiService.get(
                    '/circles/$circleId',
                    requiresAuth: true,
                  );
                  if (detailResponse.statusCode == 200 || detailResponse.statusCode == 201) {
                    final dynamic detailDecoded = jsonDecode(detailResponse.body);
                    final dynamic detailData = detailDecoded is Map<String, dynamic>
                        ? (detailDecoded['data'] ?? detailDecoded)
                        : detailDecoded;
                    if (detailData is Map<String, dynamic>) {
                      return detailData;
                    }
                  }
                } catch (e) {
                  debugPrint('Error fetching circle detail for $circleId: $e');
                }
                return null;
              }());
            }
          }
          
          final results = await Future.wait(futures);
          final List<Map<String, dynamic>> detailedCirclesJson = [];
          final List<CircleModel> circles = [];
          for (final detailData in results) {
            if (detailData != null) {
              detailedCirclesJson.add(detailData);
              final mapped = _mapCircleFromJsonSafe(detailData);
              if (mapped != null) {
                circles.add(mapped);
              }
            }
          }
          
          // Cache in SQLite database
          try {
            final cacheMap = {
              'success': true,
              'data': detailedCirclesJson,
            };
            await DatabaseService.instance.set('my_joined_circles', jsonEncode(cacheMap));
          } catch (_) {}
          if (circles.isNotEmpty) return circles;
        }
      }
    } catch (e) {
      debugPrint('Error fetching my circles from joined-circles: $e');
    }

    // Fallback: Check /my-circles endpoint
    try {
      final response = await _apiService.get(
        ApiEndpoints.myCircles,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded['items'] ?? decoded)
            : decoded;

        List<dynamic> items = [];
        if (root is List) {
          items = root;
        } else if (root is Map<String, dynamic>) {
          final possibleList =
              root['items'] ?? root['data'] ?? root['circles'] ?? root['list'];
          if (possibleList is List) {
            items = possibleList;
          }
        }

        final circles = items
            .whereType<Map<String, dynamic>>()
            .map((json) {
              final Map<String, dynamic> circleJson =
                  (json.containsKey('circle') &&
                          json['circle'] is Map<String, dynamic>)
                      ? Map<String, dynamic>.from(json['circle'] as Map<String, dynamic>)
                      : Map<String, dynamic>.from(json);
              return _mapCircleFromJsonSafe(circleJson);
            })
            .whereType<CircleModel>()
            .toList();

        if (circles.isNotEmpty) {
          try {
            final cacheMap = {
              'success': true,
              'data': items,
            };
            await DatabaseService.instance.set('my_joined_circles', jsonEncode(cacheMap));
          } catch (_) {}
          return circles;
        }
      }
    } catch (e) {
      debugPrint('Error fetching fallback my circles: $e');
    }

    // Try loading from SQLite database offline cache
    try {
      final cachedBody = await DatabaseService.instance.get('my_joined_circles');
      if (cachedBody != null && cachedBody is String) {
        final parsed = _parseCircles(cachedBody);
        if (parsed.isNotEmpty) return parsed;
      }
    } catch (e) {
      debugPrint('Error loading cached circles: $e');
    }

    return const <CircleModel>[];
  }

  /// Get cached circles for instant presentation on app startup
  Future<List<CircleModel>> getCachedMyCircles() async {
    try {
      final cachedBody = await DatabaseService.instance.get('my_joined_circles');
      if (cachedBody != null && cachedBody is String) {
        return _parseCircles(cachedBody);
      }
    } catch (_) {}
    return const <CircleModel>[];
  }

  List<CircleModel> _parseCircles(String responseBody) {
    try {
      final dynamic decoded = jsonDecode(responseBody);

      // Handle variations in response structure
      final dynamic root = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded['items'] ?? decoded)
          : decoded;

      // Aggressively find the list of items
      List<dynamic> items = [];
      if (root is List) {
        items = root;
      } else if (root is Map<String, dynamic>) {
        // Check common keys for lists
        final possibleList =
            root['items'] ?? root['data'] ?? root['circles'] ?? root['list'];
        if (possibleList is List) {
          items = possibleList;
        } else {
          // If still not found, check if any value is a list
          for (final value in root.values) {
            if (value is List) {
              items = value;
              break;
            }
          }
        }
      }

      final circles = <CircleModel>[];
      for (final item in items) {
        if (item is! Map<String, dynamic>) continue;

        // Try to get circle data directly from item, or from nested 'circle' key
        final Map<String, dynamic> circleJson =
            (item.containsKey('circle') &&
                item['circle'] is Map<String, dynamic>)
            ? item['circle'] as Map<String, dynamic>
            : item;

        final CircleModel? mapped = _mapCircleFromJsonSafe(circleJson);
        if (mapped != null) {
          // Pass the role and leadership status from the membership item
          final String? role = item['role']?.toString();
          final bool isLeader =
              (item['is_leadership_member'] == true ||
              item['is_leadership_member']?.toString() == '1' ||
              item['is_leader'] == true ||
              item['is_leader']?.toString() == '1' ||
              item['current_user']?['is_leadership_member'] == true ||
              item['current_user']?['is_leadership_member']?.toString() ==
                  '1' ||
              item['current_user']?['is_leader'] == true ||
              item['current_user']?['is_leader']?.toString() == '1' ||
              mapped.isLeadershipMember);
          circles.add(
            mapped.copyWith(
              currentUserRole: role,
              isLeadershipMember: isLeader,
            ),
          );
        }
      }
      return circles;
    } catch (_) {
      return [];
    }
  }

  Future<List<CircleModel>> fetchMyLeadershipCircles() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.myLeadershipCircles,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        final dynamic itemsDynamic = root is Map<String, dynamic>
            ? root['items']
            : root;
        final List<dynamic> items =
            (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

        final circles = <CircleModel>[];
        for (final item in items) {
          if (item is! Map<String, dynamic>) continue;

          final circleJson = item['circle'] as Map<String, dynamic>?;
          if (circleJson != null) {
            final mapped = _mapCircleFromJsonSafe(circleJson);
            if (mapped != null) {
              // Mark as leadership member since it's from this endpoint
              circles.add(mapped.copyWith(isLeadershipMember: true));
            }
          }
        }
        return circles;
      }
    } catch (e) {
      debugPrint('Error fetching leadership circles: $e');
    }
    return const <CircleModel>[];
  }

  /// Fetch a list of circles for the Circles tab
  /// (full circles directory from `/api/v1/circles`).
  ///
  /// This expects the backend to return a JSON payload with either:
  /// - { "data": { "items": [ ... ] } } or
  /// - { "items": [ ... ] } or
  /// - [ ... ]
  ///
  /// If parsing fails or the request errors out, a small curated
  /// sample list is returned instead.
  Future<List<CircleModel>> fetchFeaturedCircles() async {
    try {
      // NOTE:
      // Backend endpoint returns:
      // {
      //   "success": true,
      //   "message": null,
      //   "data": {
      //     "items": [ ... ],
      //     "pagination": { ... }
      //   }
      // }
      //
      // Our parsing below already supports this shape:
      // - it unwraps `data`
      // - then reads `items`.
      final response = await _apiService.get('/circles', requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);

        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        final dynamic itemsDynamic = root is Map<String, dynamic>
            ? root['items']
            : root;

        final List<dynamic> items =
            (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

        final circles = items
            .whereType<Map<String, dynamic>>()
            .map(_mapCircleFromJsonSafe)
            .where((c) => c != null)
            .cast<CircleModel>()
            .toList(growable: false);

        if (circles.isNotEmpty) {
          return circles;
        }
      }
    } catch (_) {
      // Ignore and fall back to local sample data.
    }

    return _sampleCircles;
  }

  /// Fetch full details for a single circle by id.
  Future<CircleModel?> fetchCircleDetails(String id) async {
    try {
      final response = await _apiService.get(
        '/circles/$id',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic data = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        if (data is Map<String, dynamic>) {
          return _mapCircleFromJsonSafe(data);
        }
      }
    } catch (_) {
      // Ignore and let caller handle null.
    }

    return null;
  }

  /// Fetch members for a specific circle.
  Future<List<CircleMember>> fetchCircleMembers(String circleId) async {
    try {
      final response = await _apiService.get(
        '/circles/$circleId/members',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic data = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        final List<dynamic> items =
            (data as List<dynamic>?) ?? const <dynamic>[];

        return items
            .whereType<Map<String, dynamic>>()
            .map(_mapMemberFromJsonSafe)
            .where((m) => m != null)
            .cast<CircleMember>()
            .toList(growable: false);
      }
    } catch (_) {
      // Swallow and fall through to empty list.
    }

    return const <CircleMember>[];
  }

  /// Fetch circle package details.
  Future<CirclePackage?> fetchCirclePackage(String circleId) async {
    try {
      final response = await _apiService.get(
        '/circles/$circleId/package',
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic data = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        if (data is Map<String, dynamic>) {
          return CirclePackage(
            circleId: (data['circle_id'] ?? '').toString(),
            circleName: (data['circle_name'] ?? '').toString(),
            addonCode: (data['addon_code'] ?? '').toString(),
            addonName: (data['addon_name'] ?? '').toString(),
            amount: (data['amount'] ?? '').toString(),
            currency: (data['currency'] ?? '').toString(),
            durationMonths:
                int.tryParse(data['duration_months']?.toString() ?? '12') ?? 12,
            joinable:
                data['joinable'] == true ||
                data['joinable']?.toString().toLowerCase() == 'true',
          );
        }
      }
    } catch (_) {
      // Ignore and return null
    }
    return null;
  }

  /// Create a checkout URL for the premium circle package
  Future<String?> createCircleCheckoutUrl(String circleId) async {
    try {
      // First try GET (as browser testing worked)
      var response = await _apiService.get(
        '/billing/circle-checkout/$circleId',
        requiresAuth: true,
      );

      // If the endpoint is strictly POST and returning 404 or 405 for GET, fallback to POST
      if (response.statusCode != 200 && response.statusCode != 201) {
        response = await _apiService.post(
          '/billing/circle-checkout/$circleId',
          requiresAuth: true,
        );
      }

      debugPrint('Circle Checkout Response Status: ${response.statusCode}');
      debugPrint('Circle Checkout Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          // Some backends wrap data in `data`, some return the payload at root.
          final dynamic data = decoded['data'] ?? decoded;

          if (data is Map<String, dynamic>) {
            // Prefer explicit checkout URL keys but gracefully fall back
            // to a few common alternatives.
            final rawUrl =
                (data['checkout_url'] ??
                        data['hostedpage_url'] ??
                        data['url'] ??
                        data['payment_url'])
                    ?.toString()
                    .trim();

            if (rawUrl != null && rawUrl.isNotEmpty) {
              return rawUrl;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error parsing checkout url: $e');
    }
    return null;
  }

  /// Submit a join request for a circle with a reason.
  ///
  /// Calls `/circle-join-requests` with:
  /// {
  ///
  /// }
  ///
  /// Returns `true` if the request was submitted successfully, otherwise `false`.
  Future<bool> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
  }) async {
    try {
      final response = await _apiService.post(
        '/circle-join-requests',
        requiresAuth: true,
        body: {'circle_id': circleId, 'reason_for_joining': reasonForJoining},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final success = decoded['success'];
          if (success == true) {
            return true;
          }
        }
      }
    } catch (_) {
      // Swallow errors; caller will treat as failure.
    }
    return false;
  }

  /// Checks if the current user already has an active (non-final) join request
  /// for the given circle.
  ///
  /// Uses `/circle-join-requests/my` and looks for an item with:
  /// - `circle_id` matching [circleId], and
  /// - `status` starting with `pending_` (e.g. `pending_cd_approval`)
  ///
  /// Returns `true` if such a request exists, otherwise `false`.
  Future<bool> hasActiveJoinRequestForCircle(String circleId) async {
    try {
      final response = await _apiService.get(
        '/circle-join-requests/my',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic data = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;
        final dynamic itemsDynamic = data is Map<String, dynamic>
            ? data['items']
            : data;
        final List<dynamic> items =
            (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

        for (final item in items) {
          if (item is! Map<String, dynamic>) continue;
          final String itemCircleId = (item['circle_id'] ?? '').toString();
          if (itemCircleId != circleId) continue;

          final String status = (item['status'] ?? '').toString();
          if (status.toLowerCase().startsWith('pending')) {
            return true;
          }
        }
      }
    } catch (_) {
      // Swallow errors; caller will treat as "no active request".
    }
    return false;
  }

  /// Fetches all circle join requests for the current user.
  ///
  /// GET `/circle-join-requests/my`
  ///
  /// Returns a list of `CircleJoinRequest` objects parsed from `data.items`.
  Future<List<CircleJoinRequest>> fetchMyJoinRequests() async {
    try {
      final response = await _apiService.get(
        '/circle-join-requests/my',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        final dynamic data = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;
        final dynamic itemsDynamic = data is Map<String, dynamic>
            ? data['items']
            : data;
        final List<dynamic> items =
            (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

        return items
            .whereType<Map<String, dynamic>>()
            .map(_mapJoinRequestFromJsonSafe)
            .whereType<CircleJoinRequest>()
            .toList(growable: false);
      }
    } catch (_) {
      // Ignore and fall through to empty list.
    }

    return const <CircleJoinRequest>[];
  }

  CircleJoinRequest? _mapJoinRequestFromJsonSafe(Map<String, dynamic> json) {
    try {
      final String id = (json['id'] ?? '').toString();
      if (id.isEmpty) return null;

      final String circleId = (json['circle_id'] ?? '').toString();
      final String reasonForJoining = (json['reason_for_joining'] ?? '')
          .toString();
      final String status = (json['status'] ?? '').toString();
      final String statusLabel = (json['status_label'] ?? '').toString();
      final String displayStatus = (json['display_status'] ?? statusLabel)
          .toString();
      final String paymentStatus = (json['payment_status'] ?? '').toString();

      final String requestedAtRaw =
          (json['requested_at'] ?? json['created_at'] ?? '').toString();
      DateTime requestedAt;
      try {
        requestedAt = DateTime.parse(requestedAtRaw);
      } catch (_) {
        requestedAt = DateTime.now();
      }

      String circleName = '';
      final circleJson = json['circle'];
      if (circleJson is Map<String, dynamic>) {
        circleName = (circleJson['name'] ?? '').toString();
      }

      return CircleJoinRequest(
        id: id,
        circleId: circleId,
        circleName: circleName,
        reasonForJoining: reasonForJoining,
        status: status,
        statusLabel: statusLabel,
        displayStatus: displayStatus,
        paymentStatus: paymentStatus,
        requestedAt: requestedAt,
      );
    } catch (_) {
      return null;
    }
  }

  CircleModel? _mapCircleFromJsonSafe(Map<String, dynamic> json) {
    try {
      final id = (json['id'] ?? json['circle_id'] ?? '').toString();
      if (id.isEmpty) return null;

      final String name = (json['name'] ?? json['title'] ?? 'Circle')
          .toString();

      // Prefer explicit tagline fields, otherwise derive a meaningful subtitle
      // from city + type or fall back to description.
      String tagline = (json['tagline'] ?? json['subtitle'] ?? '').toString();

      final String description = (json['description'] ?? json['details'] ?? '')
          .toString();

      if (tagline.isEmpty) {
        tagline = description;
      }

      final String bannerColor =
          (json['banner_color'] ?? json['color'] ?? 'purple').toString();
      final String icon = (json['icon'] ?? 'project').toString();

      final int memberCount =
          _parseInt(json['member_count']) ??
          _parseInt(json['members_count']) ??
          _parseInt(json['members']) ??
          0;
      final String activityFrequency =
          (json['meeting_frequency'] ??
                  json['activity_frequency'] ??
                  json['activity'] ??
                  '')
              .toString();

      final bool isJoined =
          json['is_member'] == true ||
          json['is_member']?.toString() == 'true' ||
          json['is_member']?.toString() == '1' ||
          json['is_joined'] == true ||
          json['is_joined']?.toString() == 'true' ||
          json['is_joined']?.toString() == '1' ||
          json['isJoined'] == true ||
          json['isJoined']?.toString() == 'true' ||
          json['isJoined']?.toString() == '1' ||
          (json['member_status']?.toString().toLowerCase() == 'approved');

      final dynamic founderJson = json['founder'];
      final dynamic directorJson = json['director'];
      final dynamic dedJson = json['ded'] ?? json['industry_director'];
      final dynamic rankingJson = json['circle_ranking'];
      final dynamic cityObj = json['city'];
      final List<dynamic> industryTags = json['industry_tags'] is List
          ? json['industry_tags']
          : [];

      return CircleModel(
        id: id,
        name: name,
        tagline: tagline,
        bannerColor: bannerColor,
        icon: icon,
        memberCount: memberCount,
        activityFrequency: activityFrequency,
        description: description,
        activities: const [],
        members: const [],
        leaders: const [],
        isJoined: isJoined,
        type: (json['type'] ?? '').toString(),
        country: (json['country'] ?? '').toString(),
        industryTag: industryTags.isNotEmpty
            ? industryTags.join(', ')
            : (json['industry_tag'] ?? json['industry'] ?? '').toString(),
        launchDate: (json['launch_date'] ?? '').toString(),
        meetingDate: (json['meeting_date'] ?? '').toString(),
        meetingRepeat: (json['meeting_repeat'] ?? '').toString(),
        cityState: cityObj is Map<String, dynamic>
            ? '${cityObj['name'] ?? ''}, ${cityObj['state'] ?? ''}'
            : (json['city_state'] ?? json['location'] ?? '').toString(),
        cityName: cityObj is Map<String, dynamic>
            ? (cityObj['name'] ?? '').toString()
            : (json['city_state'] ?? json['location'] ?? '')
                  .toString()
                  .split(',')
                  .first
                  .trim(),
        founderName: founderJson is Map<String, dynamic>
            ? (founderJson['display_name'] ?? founderJson['name'] ?? '')
            : (json['founder_name'] ?? '').toString(),
        founderCity: founderJson is Map<String, dynamic>
            ? (founderJson['city'] ?? '')
            : (json['founder_city'] ?? '').toString(),
        founderCompany: founderJson is Map<String, dynamic>
            ? (founderJson['company_name'] ?? '')
            : (json['founder_company'] ?? '').toString(),
        directorName: directorJson is Map<String, dynamic>
            ? (directorJson['name'] ?? directorJson['display_name'] ?? '')
            : (json['director_name'] ?? '').toString(),
        directorCity: directorJson is Map<String, dynamic>
            ? (directorJson['city'] ?? '')
            : (json['director_city'] ?? '').toString(),
        directorCompany: directorJson is Map<String, dynamic>
            ? (directorJson['company_name'] ?? '')
            : (json['director_company'] ?? '').toString(),
        industryDirectorName: dedJson is Map<String, dynamic>
            ? (dedJson['name'] ?? dedJson['display_name'] ?? '')
            : (json['industry_director_name'] ?? '').toString(),
        industryDirectorCity: dedJson is Map<String, dynamic>
            ? (dedJson['city'] ?? '')
            : (json['industry_director_city'] ?? '').toString(),
        industryDirectorCompany: dedJson is Map<String, dynamic>
            ? (dedJson['company_name'] ?? '')
            : (json['industry_director_company'] ?? '').toString(),
        stage: (json['circle_stage'] ?? json['stage'] ?? '').toString(),
        ranking: rankingJson is Map<String, dynamic>
            ? (rankingJson['rank'] ?? '').toString()
            : (json['ranking'] ?? '').toString(),
        medalRank: (json['medal_rank'] ?? json['rank'] ?? '').toString(),
        isLeadershipMember:
            (json['current_user']?['is_leadership_member'] == true ||
            json['current_user']?['is_leadership_member']?.toString() == '1' ||
            json['current_user']?['is_director'] == true ||
            json['current_user']?['is_director']?.toString() == '1' ||
            json['current_user']?['is_founder'] == true ||
            json['current_user']?['is_founder']?.toString() == '1' ||
            json['is_leadership_member'] == true ||
            json['is_leadership_member']?.toString() == '1' ||
            json['is_leader'] == true ||
            json['is_leader']?.toString() == '1'),
        categories:
            (json['categories'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            const [],
      );
    } catch (_) {
      return null;
    }
  }

  CircleMember? _mapMemberFromJsonSafe(Map<String, dynamic> json) {
    try {
      final user = json['user'];
      if (user is! Map<String, dynamic>) return null;

      final String id = (user['id'] ?? '').toString();
      if (id.isEmpty) return null;

      final String name = (user['name'] ?? '').toString();

      final String designation = (user['designation'] ?? '').toString().trim();
      final String company = (user['company_name'] ?? '').toString().trim();

      String username = '';
      if (designation.isNotEmpty && company.isNotEmpty) {
        username = '$designation • $company';
      } else if (designation.isNotEmpty) {
        username = designation;
      } else {
        username = company;
      }

      final String avatar = (user['profile_photo_url'] ?? '').toString();

      final String? role = json['role']?.toString();
      final String? bio = user['membership_status']?.toString();

      return CircleMember(
        id: id,
        name: name,
        username: username,
        avatar: avatar,
        companyName: company,
        role: role,
        bio: bio,
        medalRank: (user['medal_rank'] ?? user['rank'] ?? '').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  List<CircleModel> get _sampleCircles => [
    CircleModel(
      id: '1',
      name: 'Design Enthusiasts',
      tagline: 'For creative minds',
      bannerColor: 'purple',
      icon: 'design',
      memberCount: 12,
      activityFrequency: '2/month',
      description:
          'A community for design lovers to share ideas, critique work, and stay updated on the latest trends in UI/UX and product design.',
      activities: const [],
      members: const [],
      leaders: const [],
      type: 'Professional',
      country: 'India',
      industryTag: 'Design & Tech',
      launchDate: '12 Jan 2024',
      meetingDate: 'Every Second Friday',
      meetingRepeat: 'Monthly',
      cityState: 'Ahmedabad, Gujarat',
      founderName: 'Rajesh Sharma',
      founderCity: 'Ahmedabad',
      founderCompany: 'DesignLabs',
      directorName: 'Amit Patel',
      directorCity: 'Ahmedabad',
      directorCompany: 'UnityApp',
      industryDirectorName: 'Sanjay Varma',
      industryDirectorCity: 'Mumbai',
      industryDirectorCompany: 'CreativeCorp',
      stage: 'Active',
      ranking: 'Top Tier',
    ),
    CircleModel(
      id: '2',
      name: 'BuildCON Ahmedabad',
      tagline: 'Ahmedabad • Private',
      bannerColor: 'orange',
      icon: 'flame',
      memberCount: 22,
      activityFrequency: 'Weekly',
      description:
          'The premier construction and infrastructure development circle for professionals in Ahmedabad.',
      activities: const [],
      members: const [],
      leaders: const [],
      type: 'Business',
      country: 'India',
      industryTag: 'Construction',
      launchDate: '01 March 2023',
      meetingDate: 'Every Wednesday',
      meetingRepeat: 'Weekly',
      cityState: 'Ahmedabad, Gujarat',
      founderName: 'Vijay Rupani',
      founderCity: 'Ahmedabad',
      founderCompany: 'BuildWell Ltd',
      directorName: 'Karan Shah',
      directorCity: 'Ahmedabad',
      directorCompany: 'UnityApp',
      industryDirectorName: 'Hitesh Chauhan',
      industryDirectorCity: 'Surat',
      industryDirectorCompany: 'InfraGroup',
      stage: 'Growth',
      ranking: 'Platinum',
    ),
    CircleModel(
      id: '3',
      name: 'Weekend Warriors',
      tagline: 'Adventure awaits',
      bannerColor: 'green',
      icon: 'nature',
      memberCount: 23,
      activityFrequency: '4/month',
      description: 'Outdoor activities and adventures',
      activities: const [],
      members: const [],
      leaders: const [],
    ),
    CircleModel(
      id: '4',
      name: 'Side-Project Hustlers',
      tagline: 'Building on the side',
      bannerColor: 'dark',
      icon: 'project',
      memberCount: 15,
      activityFrequency: '3/month',
      description: 'For side project enthusiasts',
      activities: const [],
      members: const [],
      leaders: const [],
    ),
    CircleModel(
      id: '5',
      name: 'Book Lovers Unite',
      tagline: 'Passionate readers community',
      bannerColor: 'purple',
      icon: 'book',
      memberCount: 124,
      activityFrequency: '2/month',
      description:
          'A vibrant community for passionate readers to connect and share insights.',
      activities: const [],
      members: const [],
      leaders: const [],
    ),
  ];

}
