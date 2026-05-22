import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class VideoCacheService {
  VideoCacheService._();

  static final VideoCacheService instance = VideoCacheService._();

  static const String _cacheKey = 'unity_video_cache';

  final CacheManager _cacheManager = CacheManager(
    Config(
      _cacheKey,
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 100,
      repo: JsonCacheInfoRepository(databaseName: _cacheKey),
      fileService: HttpFileService(),
    ),
  );

  Future<File?> getCachedFile(String url) async {
    final cached = await _cacheManager.getFileFromCache(url);
    return cached?.file;
  }

  Future<File> getOrDownloadFile(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final cached = await getCachedFile(url);
    if (cached != null) return cached;
    return _cacheManager.getSingleFile(url, headers: headers).timeout(timeout);
  }

  Future<void> prefetch(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      await getOrDownloadFile(url, headers: headers, timeout: timeout);
    } catch (_) {
      // Ignore prefetch failures; runtime player has retry logic.
    }
  }

  Future<void> prefetchMany(
    List<String> urls, {
    Map<String, String>? headers,
    int limit = 3,
  }) async {
    for (var i = 0; i < urls.length && i < limit; i++) {
      await prefetch(urls[i], headers: headers);
    }
  }
}
