import 'dart:convert';

import 'package:unity/models/circle_model.dart';
import 'package:unity/services/api_service.dart';

/// Service responsible for fetching Circle data for both the Home screen
/// "circle features" row and the full Circles feed.
///
/// It tries to load data from the backend first and gracefully falls back
/// to a small set of sample circles so the UI still looks complete in
/// development or if the API is not yet available.
class CircleService {
  final ApiService _apiService;

  CircleService({ApiService? apiService}) : _apiService = apiService ?? ApiService();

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
      final response =
          await _apiService.get('/circles', requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);

        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        final dynamic itemsDynamic =
            root is Map<String, dynamic> ? root['items'] : root;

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
      final response =
          await _apiService.get('/circles/$id', requiresAuth: true);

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

  CircleModel? _mapCircleFromJsonSafe(Map<String, dynamic> json) {
    try {
      final id = (json['id'] ?? json['circle_id'] ?? '').toString();
      if (id.isEmpty) return null;

      final String name =
          (json['name'] ?? json['title'] ?? 'Circle').toString();

      // Prefer explicit tagline fields, otherwise derive a meaningful subtitle
      // from city + type or fall back to description.
      String tagline =
          (json['tagline'] ?? json['subtitle'] ?? '').toString();

      final dynamic cityJson = json['city'];
      final String cityName = cityJson is Map<String, dynamic>
          ? (cityJson['name'] ?? '').toString()
          : '';
      final String type = (json['type'] ?? '').toString();
      final String description =
          (json['description'] ?? json['details'] ?? '').toString();

      if (tagline.isEmpty) {
        final List<String> parts = [];
        if (cityName.isNotEmpty) parts.add(cityName);
        if (type.isNotEmpty) {
          final t = type[0].toUpperCase() + type.substring(1);
          parts.add(t);
        }
        tagline = parts.join(' • ');
      }

      if (tagline.isEmpty) {
        tagline = description;
      }

      final String bannerColor =
          (json['banner_color'] ?? json['color'] ?? 'purple').toString();
      final String icon = (json['icon'] ?? 'project').toString();

      final int memberCount = _parseInt(json['member_count']) ??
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
          (json['member_status']?.toString().toLowerCase() == 'approved');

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

      final String designation =
          (user['designation'] ?? '').toString().trim();
      final String company =
          (user['company_name'] ?? '').toString().trim();

      String username = '';
      if (designation.isNotEmpty && company.isNotEmpty) {
        username = '$designation • $company';
      } else if (designation.isNotEmpty) {
        username = designation;
      } else {
        username = company;
      }

      final String avatar =
          (user['profile_photo_url'] ?? '').toString();

      final String? role = json['role']?.toString();
      final String? bio = user['membership_status']?.toString();

      return CircleMember(
        id: id,
        name: name,
        username: username,
        avatar: avatar,
        role: role,
        bio: bio,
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
          description: 'A community for design lovers',
          activities: const [],
          members: const [],
          leaders: const [],
        ),
        CircleModel(
          id: '2',
          name: 'Project Phoenix',
          tagline: 'Rising from the ashes',
          bannerColor: 'orange',
          icon: 'flame',
          memberCount: 5,
          activityFrequency: '1/month',
          description: 'Building something new',
          activities: const [],
          members: const [],
          leaders: const [],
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

