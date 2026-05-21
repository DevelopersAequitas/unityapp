import 'package:unity/utils/media_url_utils.dart';

class EventGallery {
  final String id;
  final String eventName;
  final DateTime eventDate;
  final String? description;
  final String? coverUrl;
  final int imageCount;
  final int videoCount;
  final DateTime createdAt;
  final List<EventMediaItem> media;

  EventGallery({
    required this.id,
    required this.eventName,
    required this.eventDate,
    this.description,
    this.coverUrl,
    required this.imageCount,
    required this.videoCount,
    required this.createdAt,
    this.media = const [],
  });

  factory EventGallery.fromListJson(Map<String, dynamic> json) {
    final counts = json['counts'] as Map<String, dynamic>? ?? {};
    return EventGallery(
      id: json['id']?.toString() ?? '',
      eventName: json['event_name']?.toString() ?? '',
      eventDate: _parseDateTime(json['event_date']),
      description: json['description']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      imageCount: _parseInt(counts['images']),
      videoCount: _parseInt(counts['videos']),
      createdAt: _parseDateTime(json['created_at']),
      media: const [],
    );
  }

  factory EventGallery.fromDetailJson(Map<String, dynamic> json) {
    final counts = json['counts'] as Map<String, dynamic>? ?? {};
    final mediaList = (json['media'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(EventMediaItem.fromJson)
        .toList();

    return EventGallery(
      id: json['id']?.toString() ?? '',
      eventName: json['event_name']?.toString() ?? '',
      eventDate: _parseDateTime(json['event_date']),
      description: json['description']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      imageCount: _parseInt(counts['images']),
      videoCount: _parseInt(counts['videos']),
      createdAt: _parseDateTime(json['created_at']),
      media: mediaList,
    );
  }

  /// Builds a full URL for the cover image if a relative path is provided.
  String get fullCoverUrl {
    if (coverUrl == null || coverUrl!.isEmpty) return '';
    return MediaUrlUtils.resolveMediaUrl(coverUrl);
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    try {
      return DateTime.parse(value.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }
}

class EventMediaItem {
  final String id;
  final String mediaType; // 'image' or 'video'
  final String url;
  final String? thumbnailUrl;
  final String? caption;
  final DateTime createdAt;

  EventMediaItem({
    required this.id,
    required this.mediaType,
    required this.url,
    this.thumbnailUrl,
    this.caption,
    required this.createdAt,
  });

  factory EventMediaItem.fromJson(Map<String, dynamic> json) {
    return EventMediaItem(
      id: json['id']?.toString() ?? '',
      mediaType: json['media_type']?.toString() ?? 'image',
      url: json['url']?.toString() ?? '',
      thumbnailUrl: json['thumbnail_url']?.toString(),
      caption: json['caption']?.toString(),
      createdAt: EventGallery._parseDateTime(json['created_at']),
    );
  }

  /// Builds a full URL for the main media file.
  String get fullUrl {
    return MediaUrlUtils.resolveMediaUrl(url);
  }

  /// Builds a full URL for the thumbnail if available, otherwise returns empty string.
  String get fullThumbnailUrl {
    final thumb = thumbnailUrl;
    if (thumb == null || thumb.isEmpty) return '';
    return MediaUrlUtils.resolveMediaUrl(thumb);
  }

  /// URL for grid tiles: thumbnail when present, otherwise the main file URL for images.
  String get displayUrl {
    final thumb = fullThumbnailUrl;
    if (thumb.isNotEmpty) return thumb;
    if (mediaType.toLowerCase() != 'video') return fullUrl;
    return '';
  }
}


