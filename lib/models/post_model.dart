import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/utils/date_time_utils.dart';
import 'package:unity/services/members_cache_service.dart';

String? _cleanStringValue(dynamic v) {
  if (v == null) return null;
  if (v is Map) {
    final m = Map<String, dynamic>.from(v);
    // Recursively pick a clean string from common map keys
    for (final k in [
      'name',
      'formatted_location',
      'formattedLocation',
      'cityName',
      'city_name',
      'title',
      'label',
      'value',
      'category_name',
      'company_name',
      'companyName',
      'subcategory_level4',
      'level4_category',
      'level3_category',
    ]) {
      final subVal = m[k];
      if (subVal is String && subVal.trim().isNotEmpty && subVal.trim() != 'null') {
        return subVal.trim();
      }
    }
    return null;
  }
  if (v is List) {
    if (v.isNotEmpty) return _cleanStringValue(v.first);
    return null;
  }
  final s = v.toString().trim();
  if (s.isEmpty || s == 'null') return null;
  if (s.startsWith('{') && s.endsWith('}')) return null;
  if (s.startsWith('Instance of ')) return null;
  return s;
}

String? _pickNonEmptyString(Map<String, dynamic>? m, List<String> keys) {
  if (m == null) return null;
  for (final k in keys) {
    final v = m[k];
    final cleaned = _cleanStringValue(v);
    if (cleaned != null && cleaned.isNotEmpty) return cleaned;
  }
  return null;
}

/// Flattens nested user-like API payloads (user / data / attributes / profile, etc.).
Map<String, dynamic> _deepCollectUserFields(Map<String, dynamic> json) {
  final acc = <String, dynamic>{};

  void mergeIn(Map<String, dynamic>? src, int depth) {
    if (src == null || depth > 6) return;
    acc.addAll(src);

    final data = src['data'];
    if (data is Map<String, dynamic>) {
      acc.addAll(data);
      final attrs = data['attributes'];
      if (attrs is Map<String, dynamic>) acc.addAll(attrs);
    }
    final attrs = src['attributes'];
    if (attrs is Map<String, dynamic>) acc.addAll(attrs);

    for (final pk in [
      'profile',
      'user_profile',
      'member_profile',
      'peer_profile',
      'user_details',
      'peer_details',
      'details',
    ]) {
      final p = src[pk];
      if (p is Map<String, dynamic>) mergeIn(p, depth + 1);
    }
  }

  // Merge top-level json fields first
  mergeIn(Map<String, dynamic>.from(json), 0);

  for (final key in [
    'user',
    'member',
    'peer',
    'author',
    'liker',
    'liked_by',
    'profile',
    'user_profile',
    'member_profile',
    'peer_profile',
    'sender',
    'actor',
    'creator',
    'owner',
    'commenter',
    'user_details',
    'user_data',
    'account',
  ]) {
    final v = json[key];
    if (v is Map<String, dynamic>) mergeIn(v, 0);
  }

  return acc;
}

String _resolveDisplayName(Map<String, dynamic> userLike) {
  final direct = _pickNonEmptyString(userLike, [
    'display_name',
    'displayName',
    'full_name',
    'fullName',
    'name',
    'first_name',
    'firstName',
    'last_name',
    'lastName',
    'nickname',
    'public_name',
    'username',
    'user_name',
    'peer_name',
    'member_name',
  ]);
  if (direct != null) return direct;

  final fn = _pickNonEmptyString(userLike, ['first_name', 'firstName']) ?? '';
  final ln = _pickNonEmptyString(userLike, ['last_name', 'lastName']) ?? '';
  final combined = '$fn $ln'.trim();
  if (combined.isNotEmpty) return combined;

  final email = _pickNonEmptyString(userLike, [
    'email',
    'email_address',
    'emailAddress',
  ]);
  if (email != null && email.contains('@')) {
    return email.split('@').first;
  }

  final company = _pickNonEmptyString(userLike, [
    'company_name',
    'companyName',
  ]);
  if (company != null) return company;

  return 'Unknown User';
}

String? _resolveProfilePhotoUrl(Map<String, dynamic> userLike) {
  String? url;
  final direct = _pickNonEmptyString(userLike, [
    'profile_photo_url',
    'profilePhotoUrl',
    'avatar_url',
    'avatarUrl',
    'photo_url',
    'image_url',
    'avatar',
    'profile_pic',
    'profilePic',
    'photo',
    'image',
  ]);
  if (direct != null) {
    url = direct;
  } else {
    final photo = userLike['profile_photo'] ?? userLike['avatar'] ?? userLike['profile_pic'];
    if (photo is Map<String, dynamic>) {
      url = _pickNonEmptyString(photo, ['url', 'path', 'location']);
    } else if (photo != null) {
      final s = photo.toString().trim();
      if (s.isNotEmpty) url = s;
    }
  }
  return url != null ? MediaUrlUtils.resolveMediaUrl(url) : null;
}

class AcceptedBy {
  final String id;
  final String name;
  final String? companyName;
  final String? city;

  AcceptedBy({
    required this.id,
    required this.name,
    this.companyName,
    this.city,
  });

  factory AcceptedBy.fromJson(Map<String, dynamic> json) {
    return AcceptedBy(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      companyName: json['company_name']?.toString(),
      city: json['city']?.toString(),
    );
  }
}

class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final DateTime timestamp;
  final PostType type;
  final String? imageUrl;
  final String? videoUrl;
  final LinkPreview? linkPreview;
  final int likes;
  final int comments;
  final bool isLiked;
  final List<CommentModel> commentList;
  final String? medalRank;
  final List<String> tags;
  final AcceptedBy? acceptedBy;
  final bool isVerifiedPeer;
  final String? visibility;
  final String? circleId;

  final String? requirementId;
  final double? mediaWidth;
  final double? mediaHeight;

  PostModel({
    required this.id,
    this.requirementId,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    required this.timestamp,
    required this.type,
    this.imageUrl,
    this.videoUrl,
    this.linkPreview,
    required this.likes,
    required this.comments,
    required this.isLiked,
    this.commentList = const [],
    this.medalRank,
    this.mediaWidth,
    this.mediaHeight,
    this.tags = const [],
    this.acceptedBy,
    this.isVerifiedPeer = false,
    this.visibility,
    this.circleId,
  });

  double get aspectRatio {
    if (mediaWidth != null && mediaHeight != null && mediaHeight! > 0) {
      return mediaWidth! / mediaHeight!;
    }
    return 4 / 5; // Instagram portrait ratio (4:5) fallback
  }

  /// Factory method to create PostModel from JSON
  factory PostModel.fromJson(Map<String, dynamic> json) {
    // Parse author information
    final author = json['author'] is Map<String, dynamic>
        ? json['author'] as Map<String, dynamic>
        : <String, dynamic>{};
    final authorFields = author.isEmpty
        ? <String, dynamic>{}
        : _deepCollectUserFields({'user': author});
    final authorId =
        _pickNonEmptyString(authorFields, ['id']) ??
        author['id']?.toString() ??
        '';
    final displayName = author.isEmpty
        ? 'Unknown User'
        : _resolveDisplayName(authorFields);
    final profilePhotoUrl = author.isEmpty
        ? null
        : _resolveProfilePhotoUrl(authorFields);
    final medalRank =
        _pickNonEmptyString(authorFields, [
          'medal_rank',
          'rank',
          'medalRank',
        ]) ??
        _pickNonEmptyString(author, ['medal_rank', 'rank', 'medalRank']) ??
        _pickNonEmptyString(json, ['medal_rank', 'rank', 'medalRank']);

    // Parse media
    final mediaList = json['media'] as List<dynamic>? ?? [];
    String? imageUrl;
    String? videoUrl;
    double? mediaWidth;
    double? mediaHeight;
    PostType postType = PostType.text;

    if (mediaList.isNotEmpty) {
      // Get first media item (or handle multiple images)
      final firstMedia = mediaList[0] as Map<String, dynamic>;
      final mediaType = firstMedia['type']?.toString() ?? 'image';
      final mediaUrl = firstMedia['url']?.toString();

      // Try to parse dimensions if available
      mediaWidth = double.tryParse(firstMedia['width']?.toString() ?? '');
      mediaHeight = double.tryParse(firstMedia['height']?.toString() ?? '');

      if (mediaType == 'image' && mediaUrl != null) {
        imageUrl = MediaUrlUtils.resolveMediaUrl(mediaUrl);
        postType = PostType.image;
      } else if (mediaType == 'video' && mediaUrl != null) {
        videoUrl = MediaUrlUtils.resolveMediaUrl(mediaUrl);
        postType = PostType.video;
      }
    }

    // Try to parse creative_media if imageUrl and videoUrl are still null
    if (imageUrl == null && videoUrl == null) {
      final creativeMediaList = json['creative_media'] as List<dynamic>? ?? [];
      if (creativeMediaList.isNotEmpty) {
        final firstCreative = creativeMediaList[0] as Map<String, dynamic>;
        final mediaType = firstCreative['media_type']?.toString() ?? 'image';
        final mediaUrl =
            firstCreative['media_url']?.toString() ??
            firstCreative['url']?.toString();

        mediaWidth = double.tryParse(firstCreative['width']?.toString() ?? '');
        mediaHeight = double.tryParse(
          firstCreative['height']?.toString() ?? '',
        );

        if (mediaType == 'image' && mediaUrl != null) {
          imageUrl = MediaUrlUtils.resolveMediaUrl(mediaUrl);
          postType = PostType.image;
        } else if (mediaType == 'video' && mediaUrl != null) {
          videoUrl = MediaUrlUtils.resolveMediaUrl(mediaUrl);
          postType = PostType.video;
        }
      }
    }

    // Try to parse activity_creative if imageUrl and videoUrl are still null (e.g., in /posts/feed)
    if (imageUrl == null && videoUrl == null) {
      final activityCreative =
          json['activity_creative'] as Map<String, dynamic>?;
      if (activityCreative != null) {
        final creativeUrl = activityCreative['creative_url']?.toString();
        if (creativeUrl != null && creativeUrl.trim().isNotEmpty) {
          imageUrl = MediaUrlUtils.resolveMediaUrl(creativeUrl);
          postType = PostType.image;
        }
      }
    }

    // Parse timestamp
    DateTime timestamp;
    try {
      final createdAt = json['created_at']?.toString() ?? '';
      timestamp = DateTimeUtils.parseToUtc(createdAt);
    } catch (e) {
      timestamp = DateTime.now();
    }

    // Parse content (API may use content_text, content, or caption)
    final contentText =
        json['content_text']?.toString() ??
        json['content']?.toString() ??
        json['caption']?.toString() ??
        '';

    // Parse counts
    final likesCount = json['likes_count'] is int
        ? json['likes_count']
        : (int.tryParse(json['likes_count']?.toString() ?? '0') ?? 0);

    final commentsCount = json['comments_count'] is int
        ? json['comments_count']
        : (int.tryParse(json['comments_count']?.toString() ?? '0') ?? 0);

    // Parse is_liked_by_me or liked_by_me
    final isLiked =
        json['is_liked_by_me'] == true || json['liked_by_me'] == true;

    // Parse is_verified_peer
    final isVerifiedPeer =
        json['is_verified_peer'] == true ||
        author['is_verified_peer'] == true ||
        authorFields['is_verified_peer'] == true ||
        json['is_verified'] == true ||
        author['is_verified'] == true ||
        authorFields['is_verified'] == true ||
        json['has_certificate'] == true ||
        author['has_certificate'] == true ||
        authorFields['has_certificate'] == true ||
        json['is_verified_peer_member'] == true ||
        author['is_verified_peer_member'] == true ||
        authorFields['is_verified_peer_member'] == true ||
        json['has_global_peer_certificate'] == true ||
        author['has_global_peer_certificate'] == true ||
        authorFields['has_global_peer_certificate'] == true ||
        json['is_verified_member'] == true ||
        author['is_verified_member'] == true ||
        authorFields['is_verified_member'] == true;

    final requirementId =
        json['requirement_id']?.toString() ??
        json['requirementId']?.toString() ??
        json['activity_id']?.toString() ??
        (json['requirement'] is Map ? json['requirement']['id']?.toString() : null);

    // Parse visibility & circle_id
    final visibility = json['visibility']?.toString();
    final circleId = json['circle_id']?.toString();

    return PostModel(
      id: json['id']?.toString() ?? '',
      requirementId: requirementId,
      userId: authorId,
      userName: displayName,
      userAvatar: profilePhotoUrl ?? '',
      content: contentText,
      timestamp: timestamp,
      type: postType,
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      likes: likesCount,
      comments: commentsCount,
      isLiked: isLiked,
      commentList: const [],
      medalRank: medalRank,
      mediaWidth: mediaWidth,
      mediaHeight: mediaHeight,
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          [],
      acceptedBy:
          json['accepted_by'] != null &&
              json['accepted_by'] is Map<String, dynamic>
          ? AcceptedBy.fromJson(json['accepted_by'] as Map<String, dynamic>)
          : null,
      isVerifiedPeer: isVerifiedPeer,
      visibility: visibility,
      circleId: circleId,
    );
  }

  PostModel copyWith({
    String? id,
    String? requirementId,
    String? userId,
    String? userName,
    String? userAvatar,
    String? content,
    DateTime? timestamp,
    PostType? type,
    String? imageUrl,
    String? videoUrl,
    LinkPreview? linkPreview,
    int? likes,
    int? comments,
    bool? isLiked,
    List<CommentModel>? commentList,
    String? medalRank,
    List<String>? tags,
    AcceptedBy? acceptedBy,
    bool? isVerifiedPeer,
    String? visibility,
    String? circleId,
  }) {
    return PostModel(
      id: id ?? this.id,
      requirementId: requirementId ?? this.requirementId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      linkPreview: linkPreview ?? this.linkPreview,
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      isLiked: isLiked ?? this.isLiked,
      commentList: commentList ?? this.commentList,
      medalRank: medalRank ?? this.medalRank,
      tags: tags ?? this.tags,
      acceptedBy: acceptedBy ?? this.acceptedBy,
      isVerifiedPeer: isVerifiedPeer ?? this.isVerifiedPeer,
      visibility: visibility ?? this.visibility,
      circleId: circleId ?? this.circleId,
    );
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp.toLocal());

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

enum PostType { text, image, video, link }

class LinkPreview {
  final String url;
  final String title;
  final String? description;
  final String? imageUrl;
  final String? siteName;

  LinkPreview({
    required this.url,
    required this.title,
    this.description,
    this.imageUrl,
    this.siteName,
  });
}

Map<String, dynamic>? _getMemberFromCache(String userId) {
  if (userId.isEmpty) return null;
  final currentUserId = MembersCacheService.instance.currentUserId;
  if (currentUserId != null && userId == currentUserId && MembersCacheService.instance.currentUserProfile != null) {
    final prof = MembersCacheService.instance.currentUserProfile!;
    if (prof['user'] is Map) {
      final userMap = Map<String, dynamic>.from(prof['user']);
      userMap.addAll(prof);
      return userMap;
    }
    return prof;
  }
  for (final m in MembersCacheService.instance.cachedMembers) {
    final mId = m['id']?.toString() ??
        m['user_id']?.toString() ??
        m['member_id']?.toString() ??
        '';
    if (mId == userId) return m;
    if (m['user'] is Map && m['user']['id']?.toString() == userId) return m;
  }
  return null;
}

class CommentModel {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String? designation;
  final String? companyName;
  final String? category;
  final String? city;
  final String? country;
  final bool isVerified;
  final int impactScore;
  final String content;
  final DateTime timestamp;
  final int likes;
  final bool isLiked;

  CommentModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    this.designation,
    this.companyName,
    this.category,
    this.city,
    this.country,
    this.isVerified = false,
    this.impactScore = 0,
    required this.content,
    required this.timestamp,
    this.likes = 0,
    this.isLiked = false,
  });

  /// Factory method to create CommentModel from JSON
  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final userLike = _deepCollectUserFields(json);
    final userMap = (json['user'] is Map<String, dynamic>)
        ? json['user'] as Map<String, dynamic>
        : ((json['author'] is Map<String, dynamic>)
            ? json['author'] as Map<String, dynamic>
            : ((json['member'] is Map<String, dynamic>)
                ? json['member'] as Map<String, dynamic>
                : null));

    final userId = _pickNonEmptyString(userMap!, ['id', 'user_id', 'userId']) ??
        json['user_id']?.toString() ??
        json['userId']?.toString() ??
        _pickNonEmptyString(userLike, ['user_id', 'userId', 'peer_id', 'member_id', 'id']) ??
        '';

    String displayName = _resolveDisplayName(userLike);
    if ((displayName == 'Unknown User' || displayName.trim().isEmpty)) {
      final curId = MembersCacheService.instance.currentUserId;
      if (userId.isNotEmpty && curId != null && userId == curId) {
        final curName = MembersCacheService.instance.currentUserDisplayName;
        if (curName != null && curName.isNotEmpty) {
          displayName = curName;
        }
      }
    }
    if ((displayName == 'Unknown User' || displayName.trim().isEmpty) && userId.isNotEmpty) {
      final cached = _getMemberFromCache(userId);
      if (cached != null) {
        final mName = _pickNonEmptyString(cached, ['display_name', 'name', 'full_name', 'firstName']);
        if (mName != null && mName.isNotEmpty) {
          displayName = mName;
        }
      }
    }

    String? profilePhotoUrl = _resolveProfilePhotoUrl(userLike);
    final curId = MembersCacheService.instance.currentUserId;
    if ((profilePhotoUrl == null || profilePhotoUrl.isEmpty) &&
        userId.isNotEmpty &&
        curId != null &&
        userId == curId) {
      profilePhotoUrl = MembersCacheService.instance.currentUserAvatarUrl;
    }
    if ((profilePhotoUrl == null || profilePhotoUrl.isEmpty) && userId.isNotEmpty) {
      final cached = _getMemberFromCache(userId);
      if (cached != null) {
        profilePhotoUrl = _resolveProfilePhotoUrl(cached);
      }
    }

    final designation = _pickNonEmptyString(userLike, [
      'designation',
      'designation_name',
      'role',
      'title',
      'job_title',
      'position',
    ]);

    final companyName = _pickNonEmptyString(userLike, [
      'company_name',
      'companyName',
      'company',
      'business_name',
      'businessName',
      'business',
      'organization',
    ]);

    final category = _pickNonEmptyString(userLike, [
      'subcategory_level4',
      'level4_category',
      'level4Category',
      'level_4_category',
      'subcategory',
      'category',
      'category_name',
      'business_category',
      'business_type',
      'industry',
    ]);

    final city = _pickNonEmptyString(userLike, [
      'city_name',
      'cityName',
      'city',
      'location',
      'city_title',
    ]);

    final country = _pickNonEmptyString(userLike, [
      'country',
      'country_name',
      'countryName',
    ]);

    final isVerified = userLike['is_verified'] == true ||
        userLike['is_verified_peer'] == true ||
        userLike['isVerified'] == true ||
        userLike['isVerifiedPeer'] == true;

    final rawImpact = userLike['impact_coin'] ??
        userLike['impact_coins'] ??
        userLike['coins_balance'] ??
        userLike['impact_score'] ??
        userLike['total_life_impact'] ??
        userLike['life_impacted_count'] ??
        userLike['lives_impacted'] ??
        userLike['lives_impacted_count'] ??
        userLike['coins'];
    final impactScore = rawImpact != null ? (int.tryParse(rawImpact.toString()) ?? 0) : 0;

    // Parse timestamp
    DateTime timestamp;
    try {
      final createdAt = json['created_at']?.toString() ??
          json['createdAt']?.toString() ??
          json['timestamp']?.toString() ??
          '';
      timestamp = DateTimeUtils.parseToUtc(createdAt);
    } catch (e) {
      timestamp = DateTime.now();
    }

    // Parse content
    final contentText = json['content']?.toString() ?? '';

    return CommentModel(
      id: json['id']?.toString() ?? '',
      userId: userId,
      userName: displayName.isNotEmpty ? displayName : 'Member',
      userAvatar: profilePhotoUrl ?? '',
      designation: designation,
      companyName: companyName,
      category: category,
      city: city,
      country: country,
      isVerified: isVerified,
      impactScore: impactScore,
      content: contentText,
      timestamp: timestamp,
      likes: json['likes'] is int ? json['likes'] as int : 0,
      isLiked: json['is_liked'] == true || json['isLiked'] == true,
    );
  }

  String? get resolvedDesignation {
    if (designation != null && designation!.trim().isNotEmpty && designation!.trim() != 'null') {
      return designation!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'designation',
        'designation_name',
        'role',
        'title',
        'job_title',
        'position',
      ]);
    }
    return null;
  }

  String? get resolvedCompanyName {
    if (companyName != null && companyName!.trim().isNotEmpty && companyName!.trim() != 'null') {
      return companyName!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'company_name',
        'companyName',
        'company',
        'business_name',
        'businessName',
        'business',
        'organization',
      ]);
    }
    return null;
  }

  String? get resolvedCategory {
    if (category != null && category!.trim().isNotEmpty && category!.trim() != 'null') {
      return category!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'subcategory_level4',
        'level4_category',
        'level4Category',
        'level_4_category',
        'subcategory',
        'category',
        'category_name',
        'business_category',
        'business_type',
        'industry',
      ]);
    }
    return null;
  }

  String? get resolvedCity {
    if (city != null && city!.trim().isNotEmpty && city!.trim() != 'null') {
      return city!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'city_name',
        'cityName',
        'city',
        'location',
        'city_title',
      ]);
    }
    return null;
  }

  String? get resolvedCountry {
    if (country != null && country!.trim().isNotEmpty && country!.trim() != 'null') {
      return country!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'country',
        'country_name',
        'countryName',
      ]);
    }
    return null;
  }

  String? get resolvedCityLabel {
    final c = resolvedCity;
    final co = resolvedCountry;
    if (c != null && c.trim().isNotEmpty && c.trim() != 'null') {
      final cleanCity = c.trim();
      if (co != null &&
          co.trim().isNotEmpty &&
          co.trim() != 'null' &&
          !cleanCity.toLowerCase().contains(co.trim().toLowerCase())) {
        return '$cleanCity, ${co.trim()}';
      }
      return cleanCity;
    }
    if (co != null && co.trim().isNotEmpty && co.trim() != 'null') {
      return co.trim();
    }
    return null;
  }

  bool get resolvedIsVerified {
    if (isVerified) return true;
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return cached['is_verified'] == true ||
          cached['is_verified_peer'] == true ||
          cached['isVerified'] == true ||
          cached['isVerifiedPeer'] == true;
    }
    return false;
  }

  int get resolvedImpactScore {
    if (impactScore > 0) return impactScore;
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      final raw = cached['impact_coin'] ??
          cached['impact_coins'] ??
          cached['coins_balance'] ??
          cached['impact_score'] ??
          cached['total_life_impact'] ??
          cached['life_impacted_count'] ??
          cached['lives_impacted'] ??
          cached['lives_impacted_count'] ??
          cached['coins'];
      if (raw != null) {
        return int.tryParse(raw.toString()) ?? 0;
      }
    }
    return 0;
  }

  CommentModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatar,
    String? designation,
    String? companyName,
    String? category,
    String? city,
    String? country,
    bool? isVerified,
    int? impactScore,
    String? content,
    DateTime? timestamp,
    int? likes,
    bool? isLiked,
  }) {
    return CommentModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      designation: designation ?? this.designation,
      companyName: companyName ?? this.companyName,
      category: category ?? this.category,
      city: city ?? this.city,
      country: country ?? this.country,
      isVerified: isVerified ?? this.isVerified,
      impactScore: impactScore ?? this.impactScore,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      likes: likes ?? this.likes,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'display_name': userName,
      'profile_photo_url': userAvatar,
      'designation': designation,
      'company_name': companyName,
      'subcategory_level4': category,
      'level4_category': category,
      'category': category,
      'city': city,
      'country': country,
      'is_verified': isVerified,
      'impact_coin': impactScore,
      'impact_coins': impactScore,
      'coins_balance': impactScore,
      'impact_score': impactScore,
      'content': content,
      'created_at': timestamp.toIso8601String(),
      'likes': likes,
      'is_liked': isLiked,
      'user': {
        'id': userId,
        'display_name': userName,
        'profile_photo_url': userAvatar,
        'city': city,
        'country': country,
        'designation': designation,
        'company_name': companyName,
        'subcategory_level4': category,
        'level4_category': category,
        'impact_coin': impactScore,
        'impact_coins': impactScore,
        'coins_balance': impactScore,
        'is_verified': isVerified,
      }
    };
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp.toLocal());

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }
}

class LikeModel {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String? designation;
  final String? companyName;
  final String? category;
  final String? city;
  final String? country;
  final bool isVerified;
  final int impactScore;
  final DateTime timestamp;

  LikeModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    this.designation,
    this.companyName,
    this.category,
    this.city,
    this.country,
    this.isVerified = false,
    this.impactScore = 0,
    required this.timestamp,
  });

  /// Factory method to create LikeModel from JSON
  factory LikeModel.fromJson(Map<String, dynamic> json) {
    final userLike = _deepCollectUserFields(json);
    final userMap = (json['user'] is Map<String, dynamic>)
        ? json['user'] as Map<String, dynamic>
        : null;

    final userId = _pickNonEmptyString(userMap!, ['id', 'user_id', 'userId']) ??
        _pickNonEmptyString(userLike, ['id', 'user_id', 'userId', 'peer_id', 'peerId', 'member_id', 'memberId']) ??
        json['user_id']?.toString() ??
        json['userId']?.toString() ??
        json['id']?.toString() ??
        '';
    
    String displayName = _resolveDisplayName(userLike);

    // Fallback 1: Check current logged in user
    final currentUserId = MembersCacheService.instance.currentUserId;
    if ((displayName == 'Unknown User' || displayName.trim().isEmpty) &&
        userId.isNotEmpty &&
        currentUserId != null &&
        userId == currentUserId) {
      final curName = MembersCacheService.instance.currentUserDisplayName;
      if (curName != null && curName.isNotEmpty) {
        displayName = curName;
      }
    }

    // Fallback 2: Check MembersCacheService cached members
    if (displayName == 'Unknown User' || displayName.trim().isEmpty) {
      if (userId.isNotEmpty) {
        final cached = MembersCacheService.instance.cachedMembers;
        for (final m in cached) {
          final mId = m['id']?.toString() ?? m['user_id']?.toString() ?? '';
          if (mId == userId) {
            final mName = m['display_name']?.toString() ?? m['name']?.toString() ?? '';
            if (mName.isNotEmpty) {
              displayName = mName;
              break;
            }
          }
        }
      }
    }

    String? profilePhotoUrl = _resolveProfilePhotoUrl(userLike);

    // Fallback avatar for current user
    if ((profilePhotoUrl == null || profilePhotoUrl.isEmpty) &&
        userId.isNotEmpty &&
        currentUserId != null &&
        userId == currentUserId) {
      profilePhotoUrl = MembersCacheService.instance.currentUserAvatarUrl;
    }

    final designation = _pickNonEmptyString(userLike, [
      'designation',
      'designation_name',
      'role',
      'title',
      'job_title',
      'position',
    ]);

    final companyName = _pickNonEmptyString(userLike, [
      'company_name',
      'companyName',
      'company',
      'business_name',
      'businessName',
      'business',
      'organization',
    ]);

    final category = _pickNonEmptyString(userLike, [
      'subcategory_level4',
      'level4_category',
      'level4Category',
      'level_4_category',
      'subcategory',
      'category',
      'category_name',
      'business_category',
      'business_type',
      'industry',
    ]);

    final city = _pickNonEmptyString(userLike, [
      'city_name',
      'cityName',
      'city',
      'location',
      'city_title',
    ]);

    final country = _pickNonEmptyString(userLike, [
      'country',
      'country_name',
      'countryName',
    ]);

    final isVerified = userLike['is_verified'] == true ||
        userLike['is_verified_peer'] == true ||
        userLike['isVerified'] == true ||
        userLike['isVerifiedPeer'] == true;

    final rawImpact = userLike['impact_coin'] ??
        userLike['impact_coins'] ??
        userLike['coins_balance'] ??
        userLike['impact_score'] ??
        userLike['total_life_impact'] ??
        userLike['life_impacted_count'] ??
        userLike['lives_impacted'] ??
        userLike['lives_impacted_count'] ??
        userLike['coins'];
    final impactScore = rawImpact != null ? (int.tryParse(rawImpact.toString()) ?? 0) : 0;

    // Parse timestamp
    final createdAtStr = _pickNonEmptyString(userLike, [
          'liked_at',
          'likedAt',
          'created_at',
          'createdAt',
          'timestamp',
          'date',
          'created_date',
          'createdDate',
          'time',
          'updated_at',
          'updatedAt',
        ]) ??
        _pickNonEmptyString(json, [
          'liked_at',
          'likedAt',
          'created_at',
          'createdAt',
          'timestamp',
          'date',
          'created_date',
          'createdDate',
          'time',
          'updated_at',
          'updatedAt',
        ]);

    final DateTime timestamp = DateTimeUtils.parseToUtc(createdAtStr);

    return LikeModel(
      id: json['id']?.toString() ?? '',
      userId: userId,
      userName: displayName.isNotEmpty ? displayName : 'Member',
      userAvatar: profilePhotoUrl ?? '',
      designation: designation,
      companyName: companyName,
      category: category,
      city: city,
      country: country,
      isVerified: isVerified,
      impactScore: impactScore,
      timestamp: timestamp,
    );
  }

  String? get resolvedDesignation {
    if (designation != null && designation!.trim().isNotEmpty && designation!.trim() != 'null') {
      return designation!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'designation',
        'designation_name',
        'role',
        'title',
        'job_title',
        'position',
      ]);
    }
    return null;
  }

  String? get resolvedCompanyName {
    if (companyName != null && companyName!.trim().isNotEmpty && companyName!.trim() != 'null') {
      return companyName!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'company_name',
        'companyName',
        'company',
        'business_name',
        'businessName',
        'business',
        'organization',
      ]);
    }
    return null;
  }

  String? get resolvedCategory {
    if (category != null && category!.trim().isNotEmpty && category!.trim() != 'null') {
      return category!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'subcategory_level4',
        'level4_category',
        'level4Category',
        'level_4_category',
        'subcategory',
        'category',
        'category_name',
        'business_category',
        'business_type',
        'industry',
      ]);
    }
    return null;
  }

  String? get resolvedCity {
    if (city != null && city!.trim().isNotEmpty && city!.trim() != 'null') {
      return city!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'city_name',
        'cityName',
        'city',
        'location',
        'city_title',
      ]);
    }
    return null;
  }

  String? get resolvedCountry {
    if (country != null && country!.trim().isNotEmpty && country!.trim() != 'null') {
      return country!.trim();
    }
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return _pickNonEmptyString(cached, [
        'country',
        'country_name',
        'countryName',
      ]);
    }
    return null;
  }

  String? get resolvedCityLabel {
    final c = resolvedCity;
    final co = resolvedCountry;
    if (c != null && c.trim().isNotEmpty && c.trim() != 'null') {
      final cleanCity = c.trim();
      if (co != null &&
          co.trim().isNotEmpty &&
          co.trim() != 'null' &&
          !cleanCity.toLowerCase().contains(co.trim().toLowerCase())) {
        return '$cleanCity, ${co.trim()}';
      }
      return cleanCity;
    }
    if (co != null && co.trim().isNotEmpty && co.trim() != 'null') {
      return co.trim();
    }
    return null;
  }

  bool get resolvedIsVerified {
    if (isVerified) return true;
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      return cached['is_verified'] == true ||
          cached['is_verified_peer'] == true ||
          cached['isVerified'] == true ||
          cached['isVerifiedPeer'] == true;
    }
    return false;
  }

  int get resolvedImpactScore {
    if (impactScore > 0) return impactScore;
    final cached = _getMemberFromCache(userId);
    if (cached != null) {
      final raw = cached['impact_coin'] ??
          cached['impact_coins'] ??
          cached['coins_balance'] ??
          cached['impact_score'] ??
          cached['total_life_impact'] ??
          cached['life_impacted_count'] ??
          cached['lives_impacted'] ??
          cached['lives_impacted_count'] ??
          cached['coins'];
      if (raw != null) {
        return int.tryParse(raw.toString()) ?? 0;
      }
    }
    return 0;
  }

  LikeModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatar,
    String? designation,
    String? companyName,
    String? category,
    String? city,
    String? country,
    bool? isVerified,
    int? impactScore,
    DateTime? timestamp,
  }) {
    return LikeModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      designation: designation ?? this.designation,
      companyName: companyName ?? this.companyName,
      category: category ?? this.category,
      city: city ?? this.city,
      country: country ?? this.country,
      isVerified: isVerified ?? this.isVerified,
      impactScore: impactScore ?? this.impactScore,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': userName,
      'display_name': userName,
      'profile_photo_url': userAvatar,
      'designation': designation,
      'company_name': companyName,
      'subcategory_level4': category,
      'level4_category': category,
      'category': category,
      'city': city,
      'country': country,
      'is_verified': isVerified,
      'impact_coin': impactScore,
      'impact_coins': impactScore,
      'coins_balance': impactScore,
      'impact_score': impactScore,
      'liked_at': timestamp.toIso8601String(),
      'user': {
        'id': userId,
        'name': userName,
        'display_name': userName,
        'profile_photo_url': userAvatar,
        'city': city,
        'country': country,
        'company_name': companyName,
        'designation': designation,
        'subcategory_level4': category,
        'level4_category': category,
        'impact_coin': impactScore,
        'impact_coins': impactScore,
        'coins_balance': impactScore,
        'life_impacted_count': impactScore,
        'is_verified': isVerified,
      }
    };
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp.toLocal());

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
