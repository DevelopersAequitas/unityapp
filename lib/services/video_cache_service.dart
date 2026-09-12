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

  File _ensureMediaExtension(File file) {
    final pathLower = file.path.toLowerCase();
    if (pathLower.endsWith('.mp4') ||
        pathLower.endsWith('.mov') ||
        pathLower.endsWith('.m4v') ||
        pathLower.endsWith('.webm') ||
        pathLower.endsWith('.mkv')) {
      return file;
    }
    final mp4Path = '${file.path}.mp4';
    final mp4File = File(mp4Path);
    if (!mp4File.existsSync() || mp4File.lengthSync() != file.lengthSync()) {
      try {
        file.copySync(mp4Path);
      } catch (_) {
        return file;
      }
    }
    return mp4File;
  }

  Future<File?> getCachedFile(String url) async {
    try {
      final cached = await _cacheManager.getFileFromCache(url);
      if (cached?.file != null && await cached!.file.exists()) {
        return _ensureMediaExtension(cached.file);
      }
    } catch (_) {}
    return null;
  }

  Future<File> getOrDownloadFile(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final cached = await getCachedFile(url);
    if (cached != null) return cached;
    final downloaded =
        await _cacheManager.getSingleFile(url, headers: headers).timeout(timeout);
    return _ensureMediaExtension(downloaded);
  }

  Future<void> cacheLocalFile(String url, File file) async {
    try {
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        await _cacheManager.putFile(
          url,
          bytes,
          fileExtension: 'mp4',
          maxAge: const Duration(days: 7),
        );
      }
    } catch (_) {}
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
