import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class CommentDialog extends StatefulWidget {
  final PostModel post;

  const CommentDialog({super.key, required this.post});

  @override
  State<CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<CommentDialog> {
  final TextEditingController _commentController = TextEditingController();
  late List<CommentModel> _comments;
  int _commentCount = 0;

  @override
  void initState() {
    super.initState();
    _comments = List.from(widget.post.commentList);
    _commentCount = widget.post.comments;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _addComment() {
    if (_commentController.text.trim().isEmpty) return;

    final newComment = CommentModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'current_user',
      userName: 'You',
      userAvatar: '',
      content: _commentController.text.trim(),
      timestamp: DateTime.now(),
      likes: 0,
      isLiked: false,
    );

    setState(() {
      _comments.add(newComment);
      _commentCount++;
      _commentController.clear();
    });
  }

  void _toggleLikeComment(CommentModel comment) {
    setState(() {
      final index = _comments.indexWhere((c) => c.id == comment.id);
      if (index != -1) {
        _comments[index] = comment.copyWith(
          isLiked: !comment.isLiked,
          likes: comment.isLiked ? comment.likes - 1 : comment.likes + 1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'Comments',
                    style: AppTypography.title,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      Navigator.pop(
                        context,
                        widget.post.copyWith(
                          comments: _commentCount,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Comments list
            Expanded(
              child: _comments.isEmpty
                  ? const Center(
                      child: Text('No Comments Yet. Be The First!'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _comments.length,
                      itemBuilder: (context, index) {
                        final comment = _comments[index];
                        final city = comment.resolvedCity;
                        final designation = comment.resolvedDesignation;
                        final business = comment.resolvedCompanyName;
                        final category = comment.resolvedCategory;
                        final impactScore = comment.resolvedImpactScore;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UserStatusAvatar(
                                userId: comment.userId,
                                avatarUrl: comment.userAvatar,
                                userName: comment.userName,
                                size: 40,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // 1. Name & Impact score
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            comment.userName,
                                            style: AppTypography.labelMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (AppConfigService.instance.isFeatureEnabled('impact_score') && impactScore > 0) ...[
                                          const SizedBox(width: 6),
                                          Icon(Icons.person, size: 12, color: AppColor.primary),
                                          const SizedBox(width: 2),
                                          Text(
                                            '$impactScore',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColor.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),

                                    // 2. City
                                    if (city != null && city.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(
                                            Iconsax.location,
                                            size: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              city.trim(),
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: Color(0xFF64748B),
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    // 3. Designation
                                    if (designation != null && designation.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        designation.trim(),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF475569),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],

                                    // 4. Business
                                    if (business != null && business.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        business.trim(),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColor.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],

                                    // 5. Category
                                    if (category != null && category.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        category.trim(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],

                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        comment.content,
                                        style: AppTypography.bodySmall,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          comment.timeAgo,
                                          style: AppTypography.caption.copyWith(color: Colors.grey.shade600),
                                        ),
                                        const SizedBox(width: 16),
                                        InkWell(
                                          onTap: () =>
                                              _toggleLikeComment(comment),
                                          child: Row(
                                            children: [
                                              Icon(
                                                comment.isLiked
                                                    ? Icons.thumb_up
                                                    : Icons.thumb_up_outlined,
                                                size: 14,
                                                color: comment.isLiked
                                                    ? AppColor
                                                        .buttonbackgroundcolor
                                                    : Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${comment.likes}',
                                                style: AppTypography.caption.copyWith(color: Colors.grey.shade600),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            // Comment input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Add A Comment...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _addComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.send, color: AppColor.buttonbackgroundcolor),
                    onPressed: _addComment,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

