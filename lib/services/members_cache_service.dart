import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/api_service.dart';

/// A singleton in-memory cache for the members list.
/// Avoids redundant `/members` API calls across screens like
/// PeerMeetingFormScreen, DealFormScreen, ReferralPassedFormScreen, etc.
class MembersCacheService {
  MembersCacheService._();
  static final MembersCacheService instance = MembersCacheService._();

  static const String _prefsKey = 'members_cache_v1';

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
      _cachedMembers != null && _cachedMembers!.isNotEmpty;

  String? get currentUserId => _currentUserId;
  String? get currentUserDisplayName => _currentUserDisplayName;
  String? get currentUserAvatarUrl => _currentUserAvatarUrl;
  Map<String, dynamic>? get currentUserProfile => _currentUserProfile;

  /// Get members instantly if cached, otherwise fetch from API.
  /// Returns the member list as soon as possible.
  Future<List<Map<String, dynamic>>> getMembers({
    bool forceRefresh = false,
  }) async {
    // 1. Return in-memory cache if available
    if (!forceRefresh && _cachedMembers != null && _cachedMembers!.isNotEmpty) {
      return _cachedMembers!;
    }

    // 2. Try SharedPreferences cache (fast, no network)
    if (!forceRefresh) {
      final fromPrefs = await _loadFromPrefs();
      if (fromPrefs.isNotEmpty) {
        _cachedMembers = fromPrefs;
        // Refresh from API in background (non-blocking)
        _fetchFromApiInBackground();
        return _cachedMembers!;
      }
    }

    // 3. Fetch from API (blocking)
    await _fetchFromApi();
    return _cachedMembers ?? [];
  }

  List<Map<String, dynamic>> get cachedMembers => _cachedMembers ?? [];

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

    // Try SharedPreferences cache first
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

    // Try SharedPreferences cache first
    if (!forceRefresh) {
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

          // Save to SharedPreferences for offline instant access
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
      final prefs = await SharedPreferences.getInstance();
      
      // 1. Try our own cache key first
      final cached = prefs.getString(_prefsKey);
      if (cached != null && cached.isNotEmpty) {
        final data = jsonDecode(cached);
        final list = _extractMembersList(data);
        if (list.isNotEmpty) return list;
      }

      // 2. Fallback to peers_discovery_cache_v2 (populated by ConnectionService)
      final fallbackCached = prefs.getString('peers_discovery_cache_v2');
      if (fallbackCached != null && fallbackCached.isNotEmpty) {
        final data = jsonDecode(fallbackCached);
        final list = _extractMembersList(data);
        if (list.isNotEmpty) {
          final currentId = prefs.getString('current_user_id') ?? _currentUserId;
          return list.where((member) {
            final memberId = member['id']?.toString() ?? '';
            final displayName = member['display_name']?.toString() ?? '';

            if (currentId != null && currentId.isNotEmpty && memberId == currentId) {
              return false;
            }
            return displayName.isNotEmpty &&
                !displayName.toLowerCase().contains('overridden') &&
                !displayName.toLowerCase().contains('overriden');
          }).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveToPrefs(List<Map<String, dynamic>> members) async {
    try {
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
    _fetchFromApi(); // fire-and-forget
  }

  Future<void> _fetchFromApi() async {
    if (_isFetching) return;
    _isFetching = true;

    try {
      // Fetch current user ID in parallel
      final userIdFuture = getCurrentUserId();

      final apiService = ApiService();
      final response = await apiService.get(
        '/members?per_page=1000',
        requiresAuth: true,
      );

      await userIdFuture; // Ensure userId is ready

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final members = _extractMembersList(data);

        // Filter out current user and invalid members
        final validMembers = members.where((member) {
          final memberId = member['id']?.toString() ?? '';
          final displayName = member['display_name']?.toString() ?? '';

          // Filter out current user
          if (_currentUserId != null &&
              _currentUserId!.isNotEmpty &&
              memberId == _currentUserId) {
            return false;
          }

          // Filter out invalid display names
          return displayName.isNotEmpty &&
              !displayName.toLowerCase().contains('overridden') &&
              !displayName.toLowerCase().contains('overriden');
        }).toList();

        _cachedMembers = validMembers;
        await _saveToPrefs(validMembers);
      }
    } catch (_) {
      // Silently fail — we'll try again next time
    } finally {
      _isFetching = false;
    }
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return List<Map<String, dynamic>>.from(dataMap['items']);
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return List<Map<String, dynamic>>.from(data['items']);
      } else if (data.containsKey('data') && data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
    } else if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }
}
