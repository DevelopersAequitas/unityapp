import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';

/// A singleton in-memory cache for the members list.
/// Avoids redundant `/members` API calls across screens like
/// PeerMeetingFormScreen, DealFormScreen, ReferralPassedFormScreen, etc.
class MembersCacheService {
  MembersCacheService._();
  static final MembersCacheService instance = MembersCacheService._();

  static const String _prefsKey = 'members_cache_v2';
  static const String _dbKey = 'cached_all_members_v2';

  /// In-memory cached members list (raw JSON maps).
  List<Map<String, dynamic>>? _cachedMembers;

  /// Current user ID (cached alongside members).
  String? _currentUserId;

  /// Current user display name (cached alongside members).
  String? _currentUserDisplayName;

  /// Current user avatar URL (cached alongside members).
  String? _currentUserAvatarUrl;

  /// Current user profile map.
  Map<String, dynamic>? _currentUserProfile;

  /// Whether a fetch is currently in progress.
  bool _isFetching = false;

  /// Returns true if members are already available (in-memory or SharedPrefs).
  bool get hasCachedMembers =>
      _cachedMembers != null && _cachedMembers!.length >= 300;

  String? get currentUserId => _currentUserId;
  String? get currentUserDisplayName => _currentUserDisplayName;
  String? get currentUserAvatarUrl => _currentUserAvatarUrl;
  Map<String, dynamic>? get currentUserProfile => _currentUserProfile;

  /// Get members instantly if cached, otherwise fetch from API.
  /// Returns the member list as soon as possible.
  Future<List<Map<String, dynamic>>> getMembers({
    bool forceRefresh = false,
  }) async {
    // 1. Return in-memory cache if available and complete
    if (!forceRefresh && _cachedMembers != null && _cachedMembers!.length >= 300) {
      return _cachedMembers!;
    }

    // 2. Try SharedPreferences cache (fast, no network)
    if (!forceRefresh) {
      final fromPrefs = await _loadFromPrefs();
      if (fromPrefs.length >= 300) {
        _cachedMembers = fromPrefs;
        // Refresh from API in background (non-blocking)
        _fetchFromApiInBackground();
        return _cachedMembers!;
      }
    }

    // 3. Fetch all pages from API (blocking)
    return await fetchAllMembers();
  }

  List<Map<String, dynamic>> get cachedMembers => _cachedMembers ?? [];

  /// Look up a cached member by ID.
  Map<String, dynamic>? getMemberById(String id) {
    if (id.isEmpty || _cachedMembers == null) return null;
    return _cachedMembers!.where((m) {
      final memberId = m['id']?.toString();
      final userId = m['user_id']?.toString() ??
          (m['user'] is Map ? m['user']['id']?.toString() : null);
      return memberId == id || userId == id;
    }).firstOrNull;
  }

  /// Pre-warm the cache. Call this early (e.g., on app startup or home screen).
  /// Loads from preferences into memory and refreshes from the API in the background.
  Future<void> preWarm() async {
    if (_cachedMembers != null && _cachedMembers!.isNotEmpty) return;

    try {
      final fromPrefs = await _loadFromPrefs();
      if (fromPrefs.isNotEmpty) {
        _cachedMembers = fromPrefs;
      }
    } catch (_) {}

    _fetchFromApiInBackground();
  }

  /// Fetch current user ID if not already cached.
  Future<String?> getCurrentUserId() async {
    if (_currentUserId != null && _currentUserId!.isNotEmpty) {
      return _currentUserId;
    }

    // Try DatabaseService first
    try {
      final profileData = await DatabaseService.instance.get('current_user_profile');
      if (profileData != null && profileData is Map<String, dynamic>) {
        _currentUserProfile = profileData;
        final nestedUser = profileData['user'];
        final userMap = nestedUser is Map
            ? Map<String, dynamic>.from(nestedUser)
            : profileData;
        _currentUserId = userMap['id']?.toString() ?? profileData['id']?.toString() ?? '';
        _currentUserDisplayName = _parseSessionDisplayName(userMap) ?? _parseSessionDisplayName(profileData);
        _currentUserAvatarUrl = userMap['avatar']?.toString() ??
            userMap['profile_pic']?.toString() ??
            userMap['image_url']?.toString() ??
            userMap['profile_photo_url']?.toString() ??
            (userMap['profile_photo'] is Map ? userMap['profile_photo']['url']?.toString() : null) ??
            '';
        try {
          await AccessControlService.initFromProfile(userMap);
        } catch (_) {}
        return _currentUserId;
      }
    } catch (_) {}

    // Fallback to SharedPreferences cache
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getString('current_user_id');
      if (_currentUserId != null && _currentUserId!.isNotEmpty) {
        _currentUserDisplayName = prefs.getString('current_user_display_name');
        _currentUserAvatarUrl = prefs.getString('current_user_avatar_url');
        final profileStr = prefs.getString('current_user_profile');
        if (profileStr != null && profileStr.isNotEmpty) {
          _currentUserProfile = jsonDecode(profileStr) as Map<String, dynamic>;
          final nestedUser = _currentUserProfile!['user'];
          final userMap = nestedUser is Map
              ? Map<String, dynamic>.from(nestedUser)
              : _currentUserProfile!;
          try {
            await AccessControlService.initFromProfile(userMap);
          } catch (_) {}
        }
        return _currentUserId;
      }
    } catch (_) {}

    await getCurrentUserProfile();
    return _currentUserId;
  }

  /// Fetch current user profile if not already cached.
  Future<Map<String, dynamic>?> getCurrentUserProfile({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _currentUserProfile != null) {
      return _currentUserProfile;
    }

    // Try DatabaseService first
    if (!forceRefresh) {
      try {
        final profileData = await DatabaseService.instance.get('current_user_profile');
        if (profileData != null && profileData is Map<String, dynamic>) {
          _currentUserProfile = profileData;
          final nestedUser = profileData['user'];
          final userMap = nestedUser is Map
              ? Map<String, dynamic>.from(nestedUser)
              : profileData;
          _currentUserId = userMap['id']?.toString() ?? profileData['id']?.toString() ?? '';
          _currentUserDisplayName = _parseSessionDisplayName(userMap) ?? _parseSessionDisplayName(profileData);
          _currentUserAvatarUrl = userMap['avatar']?.toString() ??
              userMap['profile_pic']?.toString() ??
              userMap['image_url']?.toString() ??
              userMap['profile_photo_url']?.toString() ??
              (userMap['profile_photo'] is Map ? userMap['profile_photo']['url']?.toString() : null) ??
              '';
          try {
            await AccessControlService.initFromProfile(userMap);
          } catch (_) {}
          return _currentUserProfile;
        }
      } catch (_) {}

      // Try SharedPreferences cache second
      try {
        final prefs = await SharedPreferences.getInstance();
        _currentUserId = prefs.getString('current_user_id');
        _currentUserDisplayName = prefs.getString('current_user_display_name');
        _currentUserAvatarUrl = prefs.getString('current_user_avatar_url');
        final profileStr = prefs.getString('current_user_profile');
        if (profileStr != null && profileStr.isNotEmpty) {
          _currentUserProfile = jsonDecode(profileStr) as Map<String, dynamic>;
          final nestedUser = _currentUserProfile!['user'];
          final userMap = nestedUser is Map
              ? Map<String, dynamic>.from(nestedUser)
              : _currentUserProfile!;
          try {
            await AccessControlService.initFromProfile(userMap);
          } catch (_) {}
          return _currentUserProfile;
        }
      } catch (_) {}
    }

    // Otherwise load from API
    try {
      final apiService = ApiService();
      final response = await apiService.get('/profile', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final payload = data['data'] ?? data;
        if (payload is Map) {
          final root = Map<String, dynamic>.from(payload);
          final nestedUser = root['user'];
          final userMap = nestedUser is Map
              ? Map<String, dynamic>.from(nestedUser)
              : root;

          _currentUserId = userMap['id']?.toString() ?? root['id']?.toString() ?? '';
          _currentUserDisplayName = _parseSessionDisplayName(userMap) ?? _parseSessionDisplayName(root);
          _currentUserAvatarUrl = userMap['avatar']?.toString() ??
              userMap['profile_pic']?.toString() ??
              userMap['image_url']?.toString() ??
              userMap['profile_photo_url']?.toString() ??
              (userMap['profile_photo'] is Map ? userMap['profile_photo']['url']?.toString() : null) ??
              root['avatar']?.toString() ??
              root['profile_pic']?.toString() ??
              root['profile_photo_url']?.toString() ??
              (root['profile_photo'] is Map ? root['profile_photo']['url']?.toString() : null) ??
              '';
          _currentUserProfile = root;

          // Save to SQLite Database Cache
          await DatabaseService.instance.set('current_user_profile', root);

          // Save to SharedPreferences for offline instant access (compatibility)
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('current_user_id', _currentUserId!);
          if (_currentUserDisplayName != null) {
            await prefs.setString('current_user_display_name', _currentUserDisplayName!);
          }
          if (_currentUserAvatarUrl != null) {
            await prefs.setString('current_user_avatar_url', _currentUserAvatarUrl!);
          }
          await prefs.setString('current_user_profile', jsonEncode(root));

          try {
            await AccessControlService.initFromProfile(userMap);
          } catch (_) {}

          return _currentUserProfile;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Clear the cache (e.g., on logout).
  void clear() async {
    _cachedMembers = null;
    _currentUserId = null;
    _currentUserDisplayName = null;
    _currentUserAvatarUrl = null;
    _currentUserProfile = null;
    try {
      await DatabaseService.instance.clear();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('current_user_id');
      await prefs.remove('current_user_display_name');
      await prefs.remove('current_user_avatar_url');
      await prefs.remove('current_user_profile');
    } catch (_) {}
  }

  String? _parseSessionDisplayName(Map<String, dynamic> m) {
    for (final k in [
      'display_name',
      'displayName',
      'name',
      'full_name',
      'fullName',
    ]) {
      final v = m[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty) return s;
      }
    }
    final fn = '${m['first_name'] ?? m['firstName'] ?? ''}'.trim();
    final ln = '${m['last_name'] ?? m['lastName'] ?? ''}'.trim();
    final combined = '$fn $ln'.trim();
    if (combined.isNotEmpty) return combined;
    final email = m['email']?.toString().trim();
    if (email != null && email.contains('@')) return email.split('@').first;
    return null;
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> _loadFromPrefs() async {
    try {
      // 1. Try SQLite Database cache first
      final dbCached = await DatabaseService.instance.get(_dbKey);
      if (dbCached != null && dbCached is List) {
        final list = _normalizeMembers(dbCached);
        if (list.length >= 300) return list;
      }

      // 2. Try SharedPreferences backup
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_prefsKey);
      if (cached != null && cached.isNotEmpty) {
        final data = jsonDecode(cached);
        final list = _extractMembersList(data);
        final normalized = _normalizeMembers(list);
        if (normalized.length >= 300) return normalized;
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveToPrefs(List<Map<String, dynamic>> members) async {
    try {
      // Save to SQLite database cache
      await DatabaseService.instance.set(_dbKey, members);

      // Save to SharedPreferences backup
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'data': {'items': members},
        }),
      );
    } catch (_) {}
  }

  void _fetchFromApiInBackground() {
    if (_isFetching) return;
    fetchAllMembers(); // fire-and-forget
  }

  Future<List<Map<String, dynamic>>> fetchAllMembers() async {
    if (_isFetching) return _cachedMembers ?? [];
    _isFetching = true;

    try {
      final userIdFuture = getCurrentUserId();
      final apiService = ApiService();

      final page1Response = await apiService.get(
        '/members/limited?page=1&per_page=100',
        requiresAuth: true,
      );

      if (page1Response.statusCode != 200 && page1Response.statusCode != 201) {
        return _cachedMembers ?? [];
      }

      final page1Data = jsonDecode(page1Response.body);
      final allRawMembers = <Map<String, dynamic>>[];
      allRawMembers.addAll(_extractMembersList(page1Data));

      int lastPage = 1;
      if (page1Data is Map) {
        final meta = page1Data['meta'] is Map ? page1Data['meta'] as Map : null;
        final lp = meta?['last_page'] ?? meta?['lastPage'];
        if (lp != null) {
          lastPage = int.tryParse(lp.toString()) ?? 1;
        }
      }

      if (lastPage > 1) {
        final pageFutures = <Future>[];
        for (int p = 2; p <= lastPage; p++) {
          pageFutures.add(
            apiService.get(
              '/members/limited?page=$p&per_page=100',
              requiresAuth: true,
            ),
          );
        }

        final responses = await Future.wait(pageFutures);
        for (final r in responses) {
          if (r.statusCode == 200 || r.statusCode == 201) {
            final d = jsonDecode(r.body);
            allRawMembers.addAll(_extractMembersList(d));
          }
        }
      }

      await userIdFuture;

      final members = _normalizeMembers(allRawMembers);

      final validMembers = members.where((member) {
        final memberId = member['id']?.toString() ?? '';
        final nestedId = (member['user'] is Map)
            ? member['user']['id']?.toString() ?? ''
            : '';
        final displayName = member['display_name']?.toString() ?? '';

        if (_currentUserId != null && _currentUserId!.isNotEmpty) {
          if (memberId == _currentUserId ||
              (nestedId.isNotEmpty && nestedId == _currentUserId)) {
            return false;
          }
        }

        return displayName.isNotEmpty &&
            !displayName.toLowerCase().contains('overridden') &&
            !displayName.toLowerCase().contains('overriden');
      }).toList();

      final Map<String, Map<String, dynamic>> uniqueMembers = {};
      for (final m in validMembers) {
        final id = m['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          uniqueMembers[id] = m;
        }
      }

      final finalList = uniqueMembers.values.toList();
      _cachedMembers = finalList;
      await _saveToPrefs(finalList);
      return finalList;
    } catch (_) {
      return _cachedMembers ?? [];
    } finally {
      _isFetching = false;
    }
  }

  List<Map<String, dynamic>> _normalizeMembers(List<dynamic> rawList) {
    return rawList.map((m) {
      if (m is! Map) return <String, dynamic>{};
      final member = Map<String, dynamic>.from(m);
      
      final String name = member['display_name']?.toString() ?? member['name']?.toString() ?? '';
      final String photo = member['profile_photo_url']?.toString() ?? member['profile_photo_image']?.toString() ?? '';
      final String company = member['company_name']?.toString() ?? member['business_name']?.toString() ?? member['company']?.toString() ?? '';
      
      int? impact;
      final impactVal = member['life_impacted_count'] ?? member['total_life_impact'] ?? member['lifeImpactedCount'];
      if (impactVal != null) {
        if (impactVal is num) {
          impact = impactVal.toInt();
        } else {
          impact = int.tryParse(impactVal.toString());
        }
      }

      member['display_name'] = name;
      member['profile_photo_url'] = photo;
      member['company_name'] = company;
      if (impact != null) {
        member['life_impacted_count'] = impact;
      }
      return member;
    }).where((m) => m.isNotEmpty).toList();
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      if (map.containsKey('data')) {
        final d = map['data'];
        if (d is List) {
          return d
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else if (d is Map) {
          final dataMap = Map<String, dynamic>.from(d);
          if (dataMap.containsKey('items') && dataMap['items'] is List) {
            return (dataMap['items'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (dataMap.containsKey('data') && dataMap['data'] is List) {
            return (dataMap['data'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
      if (map.containsKey('items') && map['items'] is List) {
        return (map['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } else if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }
}
