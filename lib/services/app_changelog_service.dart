import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/models/app_changelog_model.dart';
import 'package:unity/services/api_service.dart';

/// AppChangelogService - Fetches app update changelogs from backend API
///
/// Endpoints:
///   GET /api/v1/app/changelogs  → paginated list of all changelogs
///   GET /api/v1/app-releases    → latest single release (with OS version gate fields)
class AppChangelogService {
  static const String _changelogsEndpoint = '/app/changelogs';
  static const String _releasesEndpoint = '/app-releases';

  // ── Changelog List ──────────────────────────────────────────────────────────

  /// Fetch all changelogs, optionally filtered by platform.
  ///
  /// [platform] - Optional filter: "android" or "ios".
  ///              When null, fetches changelogs for all platforms.
  /// Returns a list of [AppChangelogModel] ordered by release date descending,
  /// or an empty list on failure.
  static Future<List<AppChangelogModel>> fetchChangelogs({
    String? platform,
  }) async {
    try {
      final apiService = ApiService();

      String endpoint = _changelogsEndpoint;
      if (platform != null && platform.isNotEmpty) {
        endpoint = '$endpoint?platform=$platform';
      }

      final response = await apiService.get(
        endpoint,
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;

        if (jsonResponse['success'] == true && jsonResponse['data'] != null) {
          final dataList = jsonResponse['data'] as List<dynamic>;
          return dataList
              .map((item) =>
                  AppChangelogModel.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      } else {
        debugPrint(
          '[AppChangelogService] Failed with status: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('[AppChangelogService] Error fetching changelogs: $e');
    }

    return [];
  }

  /// Fetches the most recent changelog features for the current platform.
  ///
  /// Returns the features list of the latest changelog that matches the
  /// current device platform (android/ios) or "all".
  /// Falls back to an empty list if no changelogs are available.
  static Future<List<String>> fetchLatestFeatures() async {
    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      final changelogs = await fetchChangelogs(platform: platform);

      if (changelogs.isEmpty) {
        final allChangelogs = await fetchChangelogs();
        if (allChangelogs.isNotEmpty) {
          return allChangelogs.first.features;
        }
        return [];
      }

      return changelogs.first.features;
    } catch (e) {
      debugPrint('[AppChangelogService] Error fetching latest features: $e');
      return [];
    }
  }

  // ── Latest Release (OS Gate) ────────────────────────────────────────────────

  /// Fetches the latest single release from /app-releases.
  ///
  /// This is the endpoint that carries OS version gate fields:
  ///   - min_android_version
  ///   - min_ios_version
  ///   - is_os_update_required
  ///
  /// Returns null on any network/parse failure so callers can safely skip
  /// the check and not block the user.
  static Future<AppChangelogModel?> fetchLatestRelease() async {
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        _releasesEndpoint,
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;

        if (jsonResponse['success'] == true && jsonResponse['data'] != null) {
          final data = jsonResponse['data'];
          // API may return a single object OR a list — handle both
          if (data is Map<String, dynamic>) {
            return AppChangelogModel.fromJson(data);
          } else if (data is List && data.isNotEmpty) {
            return AppChangelogModel.fromJson(
              data.first as Map<String, dynamic>,
            );
          }
        }
      } else {
        debugPrint(
          '[AppChangelogService] fetchLatestRelease failed: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('[AppChangelogService] Error fetching latest release: $e');
    }

    return null;
  }
}
