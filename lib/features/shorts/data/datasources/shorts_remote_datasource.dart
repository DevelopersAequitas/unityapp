import 'dart:io';
import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/intro_video_model.dart';

/// Holds paginated results from the intro-videos API.
class ShortsVideosResult {
  final List<IntroVideoModel> videos;
  final int? total;

  const ShortsVideosResult({required this.videos, this.total});
}

abstract class ShortsRemoteDataSource {
  Future<ShortsVideosResult> getIntroVideos({int page = 1, int perPage = 10});
  Future<bool> toggleLike(String introVideoId, bool currentStatus);
  Future<bool> toggleBookmark(String memberId, bool currentStatus);
  Future<bool> toggleFollow(String memberId, bool currentStatus);
  Future<String> uploadShortFile(
    File file, {
    void Function(double progress)? onProgress,
  });
  Future<String?> createShort(String fileId);
}

class ShortsRemoteDataSourceImpl implements ShortsRemoteDataSource {
  final DioClient dioClient;

  ShortsRemoteDataSourceImpl({required this.dioClient});

  Dio get _dio => dioClient.dio;

  @override
  Future<String> uploadShortFile(
    File file, {
    void Function(double progress)? onProgress,
  }) async {
    final fileName = file.path.split(RegExp(r'[/\\]')).last;
    final response = await _dio.post(
      ApiEndpoints.fileUpload,
      data: FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      }),
      options: Options(
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 5),
      ),
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call((sent / total).clamp(0.0, 1.0));
      },
    );
    final data = response.data;
    final inner = data is Map ? data['data'] : null;
    final id =
        (inner is Map ? inner['id'] ?? inner['file_id'] : null) ??
        (data is Map ? data['id'] ?? data['file_id'] : null);
    if (id == null || id.toString().isEmpty)
      throw StateError('Missing uploaded file ID');
    return id.toString();
  }

  @override
  Future<String?> createShort(String fileId) async {
    final response = await _dio.post(
      ApiEndpoints.introVideos,
      data: {'file_id': fileId},
    );
    final data = response.data;
    final payload = data is Map ? data['data'] : null;
    final shortId = payload is Map
        ? payload['short_id'] ?? payload['id']
        : null;
    return shortId?.toString();
  }

  @override
  Future<ShortsVideosResult> getIntroVideos({
    int page = 1,
    int perPage = 10,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.introVideos,
      queryParameters: {
        'page': page,
        'per_page': perPage,
        'sort_by': 'created_at',
        'sort_order': 'desc',
        'order': 'desc',
      },
    );

    final data = response.data;
    List? rawList;
    int? totalCount;

    if (data is Map) {
      final inner = data['data'];
      final meta = data['meta'];
      if (meta is Map) {
        totalCount = (meta['total'] as num?)?.toInt();
      }

      if (inner is List) {
        rawList = inner;
      } else if (inner is Map) {
        rawList = (inner['data'] ?? inner['items'] ?? inner['videos']) as List?;
        final innerMeta = inner['meta'] ?? inner['pagination'];
        if (innerMeta is Map) {
          totalCount ??= (innerMeta['total'] as num?)?.toInt();
        }
      } else if (data['items'] is List) {
        rawList = data['items'] as List;
      } else if (data['videos'] is List) {
        rawList = data['videos'] as List;
      }
    } else if (data is List) {
      rawList = data;
    }

    final videos = rawList == null
        ? <IntroVideoModel>[]
        : rawList
              .whereType<Map>()
              .map(
                (json) =>
                    IntroVideoModel.fromJson(Map<String, dynamic>.from(json)),
              )
              .toList();

    return ShortsVideosResult(videos: videos, total: totalCount);
  }

  @override
  Future<bool> toggleLike(String introVideoId, bool currentStatus) async {
    try {
      final endpoint = '${ApiEndpoints.introVideos}/$introVideoId/like';
      if (currentStatus) {
        await _dio.delete(endpoint);
        return false;
      } else {
        await _dio.post(endpoint);
        return true;
      }
    } catch (_) {
      try {
        await _dio.post(
          '${ApiEndpoints.introVideos}/$introVideoId/toggle-like',
        );
        return !currentStatus;
      } catch (_) {
        return !currentStatus;
      }
    }
  }

  @override
  Future<bool> toggleBookmark(String memberId, bool currentStatus) async {
    if (currentStatus) {
      await _dio.delete(ApiEndpoints.memberBookmark(memberId));
      return false;
    } else {
      await _dio.post(ApiEndpoints.memberBookmark(memberId));
      return true;
    }
  }

  @override
  Future<bool> toggleFollow(String memberId, bool currentStatus) async {
    if (currentStatus) {
      await _dio.post(ApiEndpoints.unfollowUser(memberId));
      return false;
    } else {
      await _dio.post(ApiEndpoints.followUser(memberId));
      return true;
    }
  }
}
