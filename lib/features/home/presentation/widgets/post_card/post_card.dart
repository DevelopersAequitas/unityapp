import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'post_card_header.dart';
import 'post_card_content.dart';
import 'post_card_media.dart';
import 'post_card_actions.dart';

class PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  final VoidCallback? onDelete;
  final String? currentUserId;
  final String? currentUserDisplayName;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onReport,
    required this.onBlock,
    this.onDelete,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  void _handleDoubleTap() {
    if (!post.isLiked) {
      onLike();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 0),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PostCardHeader(
            post: post,
            currentUserId: currentUserId,
            currentUserDisplayName: currentUserDisplayName,
            onReport: onReport,
            onBlock: onBlock,
            onDelete: onDelete,
          ),
          PostCardContent(content: post.content),
          const SizedBox(height: 4),
          PostCardMedia(post: post, onDoubleTap: _handleDoubleTap),
          const SizedBox(height: 8),
          PostCardActions(
            post: post,
            onLike: onLike,
            onComment: onComment,
            onShare: onShare,
          ),
        ],
      ),
    );
  }
}
