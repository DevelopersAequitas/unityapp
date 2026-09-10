import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class CommentBottomSheet extends StatefulWidget {
  final PostModel post;

  const CommentBottomSheet({super.key, required this.post});

  @override
  State<CommentBottomSheet> createState() => _CommentBottomSheetState();
}

class _CommentBottomSheetState extends State<CommentBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  List<CommentModel> _comments = [];
  int _commentCount = 0;
  bool _isSubmittingComment = false;
  bool _isLoadingComments = true;
  final PostService _postService = PostService();

  @override
  void initState() {
    super.initState();
    _commentCount = widget.post.comments;
    _loadComments();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoadingComments = true;
    });

    try {
      final result = await _postService.fetchComments(
        widget.post.id,
        requirementId: widget.post.requirementId,
      );

      if (mounted) {
        if (result['success'] == true) {
          final data = result['data'];
          final items = data['items'] as List<dynamic>? ?? [];
          final Set<String> seen = {};
          final List<CommentModel> uniqueComments = [];

          for (final item in items) {
            if (item is Map<String, dynamic>) {
              final model = CommentModel.fromJson(item);
              final key = model.id.isNotEmpty
                  ? model.id
                  : '${model.userId}_${model.content}_${model.timestamp.millisecondsSinceEpoch}';
              if (seen.add(key)) {
                uniqueComments.add(model);
              }
            }
          }

          final parsed = items
              .map(
                (item) => CommentModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();

          final seenIds = <String>{};
          final seenKeys = <String>{};
          final deduplicated = <CommentModel>[];

          for (final c in parsed) {
            final idKey = c.id.isNotEmpty ? c.id : null;
            final contentKey = '${c.userId}_${c.content.trim()}';

            if (idKey != null && seenIds.contains(idKey)) continue;
            if (seenKeys.contains(contentKey)) continue;

            if (idKey != null) seenIds.add(idKey);
            seenKeys.add(contentKey);
            deduplicated.add(c);
          }

          setState(() {
            _comments = uniqueComments;
            _commentCount = uniqueComments.length;
            _isLoadingComments = false;
          });
        } else {
          setState(() {
            _isLoadingComments = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message'] ?? 'Failed To Load Comments'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingComments = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Loading Comments: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;
    if (_isSubmittingComment) return;

    final commentText = _commentController.text.trim();
    _commentController.clear();

    // Create optimistic comment immediately for instant UI update
    final currentUserId = MembersCacheService.instance.currentUserId ?? 'current_user';
    final currentUserName = MembersCacheService.instance.currentUserDisplayName ?? 'You';
    final currentUserAvatar = MembersCacheService.instance.currentUserAvatarUrl ?? '';
    final profile = MembersCacheService.instance.currentUserProfile;
    final optimisticComment = CommentModel(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      userId: currentUserId,
      userName: currentUserName,
      userAvatar: currentUserAvatar,
      designation: profile?['designation']?.toString(),
      companyName: profile?['company_name']?.toString() ?? profile?['companyName']?.toString(),
      category: profile?['subcategory_level4']?.toString() ?? profile?['level4_category']?.toString() ?? profile?['category']?.toString(),
      city: profile?['city']?.toString() ?? profile?['city_name']?.toString(),
      country: profile?['country']?.toString(),
      isVerified: profile?['is_verified'] == true || profile?['is_verified_peer'] == true,
      impactScore: int.tryParse((profile?['impact_coin'] ?? profile?['coins_balance'] ?? profile?['impact_score'] ?? profile?['life_impacted_count'] ?? '0').toString()) ?? 0,
      content: commentText,
      timestamp: DateTime.now(),
      likes: 0,
      isLiked: false,
    );

    // Immediately update UI optimistically
    setState(() {
      _isSubmittingComment = true;
      _comments = [optimisticComment, ..._comments]; // Add to top of list
      _commentCount++; // Increment count immediately
    });

    try {
      final result = await _postService.addComment(
        widget.post.id,
        commentText,
        requirementId: widget.post.requirementId,
      );

      if (mounted) {
        if (result['success'] == true) {
          setState(() {
            _isSubmittingComment = false;
          });

          // Immediately refresh the post feed to update comment count in post cards
          // This makes the count update instantly in the UI
          if (mounted) {
            context.read<PostFeedBloc>().add(const RefreshPostsEvent());
          }

          // Reload comments in background to get the real comment from server
          // This will replace the optimistic comment with the real one
          _loadComments();

          // Show success message (silently, no need to show since it's instant)
        } else {
          // Remove optimistic comment on error
          setState(() {
            _isSubmittingComment = false;
            _comments.removeWhere((c) => c.id == optimisticComment.id);
            _commentCount--; // Revert count
          });

          // Restore comment text on error
          _commentController.text = commentText;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed To Add Comment'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        // Remove optimistic comment on error
        setState(() {
          _isSubmittingComment = false;
          _comments.removeWhere((c) => c.id == optimisticComment.id);
          _commentCount--; // Revert count
        });

        // Restore comment text on error
        _commentController.text = commentText;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Builds a single comment item in Instagram-like style
  Widget _buildCommentItem(CommentModel comment) {
    final cityLabel = comment.resolvedCityLabel;
    final designation = comment.resolvedDesignation;
    final business = comment.resolvedCompanyName;
    final category = comment.resolvedCategory;
    final impactScore = comment.resolvedImpactScore;
    final isVerified = comment.resolvedIsVerified;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile picture
          GestureDetector(
            onTap: () {
              if (comment.userId.isNotEmpty &&
                  comment.userId != 'current_user') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        MemberProfileScreen(memberId: comment.userId),
                  ),
                );
              }
            },
            child: UserStatusAvatar(
              userId: comment.userId,
              avatarUrl: comment.userAvatar,
              userName: comment.userName,
              size: 42,
            ),
          ),
          const SizedBox(width: 12),
          // Comment content & Peer Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Peer Name, Verified Badge & Impact score
                Row(
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: () {
                          if (comment.userId.isNotEmpty &&
                              comment.userId != 'current_user') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    MemberProfileScreen(memberId: comment.userId),
                              ),
                            );
                          }
                        },
                        child: Text(
                          comment.userName.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColor.primary.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified,
                              size: 10,
                              color: AppColor.primary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'VERIFIED',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: AppColor.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (AppConfigService.instance.isFeatureEnabled(
                          'impact_score',
                        ) &&
                        impactScore > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Iconsax.coin,
                              size: 11,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$impactScore',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // 2. City & Designation Side-by-Side
                if ((cityLabel != null && cityLabel.trim().isNotEmpty) ||
                    (designation != null && designation.trim().isNotEmpty)) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (cityLabel != null && cityLabel.trim().isNotEmpty) ...[
                        const Icon(
                          Iconsax.location,
                          size: 11.5,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            cityLabel.trim(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      if (cityLabel != null &&
                          cityLabel.trim().isNotEmpty &&
                          designation != null &&
                          designation.trim().isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Container(
                            width: 3.5,
                            height: 3.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                      if (designation != null && designation.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            designation.trim(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1E293B),
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                // 3. Business & Category Side-by-Side
                if ((business != null && business.trim().isNotEmpty) ||
                    (category != null && category.trim().isNotEmpty)) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (business != null && business.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            business.trim(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColor.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      if (business != null &&
                          business.trim().isNotEmpty &&
                          category != null &&
                          category.trim().isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Container(
                            width: 3.5,
                            height: 3.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                      if (category != null && category.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            category.trim(),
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
                    ],
                  ),
                ],

                const SizedBox(height: 6),

                // Comment Content text bubble
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    comment.content,
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.black87,
                      height: 1.35,
                    ),
                  ),
                ),

                // Timestamp
                const SizedBox(height: 4),
                Text(
                  comment.timeAgo,
                  style: AppTypography.caption.withColor(
                    Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        // Ensure returning the updated PostModel with preserve like state
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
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
                        style: AppTypography.title.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          Navigator.pop(
                            context,
                            widget.post.copyWith(comments: _commentCount),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Comments list
                Expanded(
                  child: _isLoadingComments
                      ? Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        )
                      : _comments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.comment_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Comments Yet',
                                style: AppTypography.body.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Be the first to comment!',
                                style: AppTypography.body.withColor(
                                  Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          itemCount: _comments.length,
                          itemBuilder: (context, index) {
                            final comment = _comments[index];
                            return _buildCommentItem(comment);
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
                          autofocus: false,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          maxLines: null,
                          minLines: 1,
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.black87,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Add a comment...',
                            hintStyle: AppTypography.bodyMedium.copyWith(
                              color: Colors.grey.shade500,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                                width: 1.5,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: AppColor.buttonbackgroundcolor,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _addComment(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSubmittingComment
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColor.buttonbackgroundcolor,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: Icon(
                                Icons.send,
                                color: AppColor.buttonbackgroundcolor,
                              ),
                              onPressed: _addComment,
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
