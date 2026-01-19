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

  PostModel({
    required this.id,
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
  });

  /// Factory method to create PostModel from JSON
  factory PostModel.fromJson(Map<String, dynamic> json) {
    // Parse author information
    final author = json['author'] as Map<String, dynamic>? ?? {};
    final authorId = author['id']?.toString() ?? '';
    final firstName = author['first_name']?.toString() ?? '';
    final lastName = author['last_name']?.toString() ?? '';
    final displayName = author['display_name']?.toString() ?? 
                       (firstName.isNotEmpty || lastName.isNotEmpty
                           ? '$firstName $lastName'.trim()
                           : 'Unknown User');
    final profilePhotoUrl = author['profile_photo_url']?.toString();

    // Parse media
    final mediaList = json['media'] as List<dynamic>? ?? [];
    String? imageUrl;
    String? videoUrl;
    PostType postType = PostType.text;

    if (mediaList.isNotEmpty) {
      // Get first media item (or handle multiple images)
      final firstMedia = mediaList[0] as Map<String, dynamic>;
      final mediaType = firstMedia['type']?.toString() ?? 'image';
      final mediaUrl = firstMedia['url']?.toString();

      if (mediaType == 'image' && mediaUrl != null) {
        imageUrl = mediaUrl;
        postType = PostType.image;
      } else if (mediaType == 'video' && mediaUrl != null) {
        videoUrl = mediaUrl;
        postType = PostType.video;
      }
    }

    // Parse timestamp
    DateTime timestamp;
    try {
      final createdAt = json['created_at']?.toString() ?? '';
      timestamp = DateTime.parse(createdAt);
    } catch (e) {
      timestamp = DateTime.now();
    }

    // Parse content (API may use content_text, content, or caption)
    final contentText = json['content_text']?.toString() ?? 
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

    // Parse is_liked_by_me or liked_by_me (API may use either field)
    final isLiked = json['is_liked_by_me'] == true || json['liked_by_me'] == true;

    return PostModel(
      id: json['id']?.toString() ?? '',
      userId: authorId,
      userName: displayName,
      userAvatar: profilePhotoUrl ?? 'assets/peersuser.png',
      content: contentText,
      timestamp: timestamp,
      type: postType,
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      likes: likesCount,
      comments: commentsCount,
      isLiked: isLiked,
      commentList: const [],
    );
  }

  PostModel copyWith({
    String? id,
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
  }) {
    return PostModel(
      id: id ?? this.id,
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
    );
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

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

enum PostType {
  text,
  image,
  video,
  link,
}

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

class CommentModel {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final DateTime timestamp;
  final int likes;
  final bool isLiked;

  CommentModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    required this.timestamp,
    this.likes = 0,
    this.isLiked = false,
  });

  /// Factory method to create CommentModel from JSON
  factory CommentModel.fromJson(Map<String, dynamic> json) {
    // Parse user information
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final userId = user['id']?.toString() ?? json['user_id']?.toString() ?? '';
    final firstName = user['first_name']?.toString() ?? '';
    final lastName = user['last_name']?.toString() ?? '';
    final displayName = user['display_name']?.toString() ?? 
                       (firstName.isNotEmpty || lastName.isNotEmpty
                           ? '$firstName $lastName'.trim()
                           : 'Unknown User');
    final profilePhotoUrl = user['profile_photo_url']?.toString();

    // Parse timestamp
    DateTime timestamp;
    try {
      final createdAt = json['created_at']?.toString() ?? '';
      timestamp = DateTime.parse(createdAt);
    } catch (e) {
      timestamp = DateTime.now();
    }

    // Parse content
    final contentText = json['content']?.toString() ?? '';

    return CommentModel(
      id: json['id']?.toString() ?? '',
      userId: userId,
      userName: displayName,
      userAvatar: profilePhotoUrl ?? 'assets/peersuser.png',
      content: contentText,
      timestamp: timestamp,
      likes: 0, // API doesn't provide likes for comments in the response
      isLiked: false, // API doesn't provide is_liked for comments
    );
  }

  CommentModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatar,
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
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      likes: likes ?? this.likes,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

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
  final DateTime timestamp;

  LikeModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.timestamp,
  });

  /// Factory method to create LikeModel from JSON
  factory LikeModel.fromJson(Map<String, dynamic> json) {
    // Parse user information
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final userId = user['id']?.toString() ?? json['user_id']?.toString() ?? '';
    final firstName = user['first_name']?.toString() ?? '';
    final lastName = user['last_name']?.toString() ?? '';
    final displayName = user['display_name']?.toString() ?? 
                       (firstName.isNotEmpty || lastName.isNotEmpty
                           ? '$firstName $lastName'.trim()
                           : 'Unknown User');
    final profilePhotoUrl = user['profile_photo_url']?.toString();

    // Parse timestamp
    DateTime timestamp;
    try {
      final createdAt = json['created_at']?.toString() ?? '';
      timestamp = DateTime.parse(createdAt);
    } catch (e) {
      timestamp = DateTime.now();
    }

    return LikeModel(
      id: json['id']?.toString() ?? '',
      userId: userId,
      userName: displayName,
      userAvatar: profilePhotoUrl ?? 'assets/peersuser.png',
      timestamp: timestamp,
    );
  }

  LikeModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatar,
    DateTime? timestamp,
  }) {
    return LikeModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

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

