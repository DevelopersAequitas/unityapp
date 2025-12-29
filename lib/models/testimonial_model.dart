import 'dart:convert';

class TestimonialModel {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String content;
  final String? media;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String otherUserName; // The name of the other user (given or received)
  final bool isGiven; // true if this is a testimonial given by current user
  final String? otherUserProfilePhotoUrl; // Profile photo URL of the other user

  TestimonialModel({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.content,
    this.media,
    required this.createdAt,
    required this.updatedAt,
    required this.otherUserName,
    required this.isGiven,
    this.otherUserProfilePhotoUrl,
  });

  // Parse media JSON string to list of media items
  List<Map<String, dynamic>> get mediaItems {
    if (media == null || media!.isEmpty) return [];
    try {
      final parsed = jsonDecode(media!);
      if (parsed is List) {
        return List<Map<String, dynamic>>.from(parsed);
      }
    } catch (e) {
      // If parsing fails, return empty list
    }
    return [];
  }

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
    
    if (createdDay == today) {
      return 'Today';
    } else if (createdDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      final difference = now.difference(createdAt);
      if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else if (difference.inDays < 30) {
        final weeks = (difference.inDays / 7).floor();
        return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
      } else if (difference.inDays < 365) {
        final months = (difference.inDays / 30).floor();
        return months == 1 ? '1 month ago' : '$months months ago';
      } else {
        return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
      }
    }
  }
}

