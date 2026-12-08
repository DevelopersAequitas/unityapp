import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/timeline_item_entity.dart';

/// Instagram-style social engagement footer for timeline post cards.
/// Displays:
/// 1. Latest likes line: "Liked by [User] and [X] others" (tappable to open likes list)
/// 2. Latest comment preview: "[User] [Comment text]"
/// 3. "View all [X] comments" action (tappable to open comments list)
/// 4. Subtle "Add a comment..." shortcut
class TimelinePostEngagementSection extends StatelessWidget {
  final TimelineItemEntity item;
  final VoidCallback? onLikesCountTap;
  final VoidCallback? onCommentTap;

  const TimelinePostEngagementSection({
    super.key,
    required this.item,
    this.onLikesCountTap,
    this.onCommentTap,
  });

  @override
  Widget build(BuildContext context) {
    final likesCount = item.likesCount;
    final commentsCount = item.commentsCount;

    // If post has no likes and no comments, show subtle "Add a comment..." row
    if (likesCount == 0 && commentsCount == 0) {
      return _buildAddCommentRow(context);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    // Resolve liker name & avatar
    String? likerName = item.previewLikerName;
    String? likerAvatar;
    if (item.recentLikes.isNotEmpty) {
      likerName = item.recentLikes.first.displayName;
      likerAvatar = item.recentLikes.first.profilePhotoUrl;
    }

    // Resolve comments to display ("Comment by [User]: [text]" with avatar)
    final List<_CommentPreviewData> commentsToDisplay = [];
    if (item.latestComments.isNotEmpty) {
      for (final c in item.latestComments.take(1)) {
        final name = c.displayName.trim().isNotEmpty
            ? c.displayName.trim()
            : 'Member';
        if (c.content.trim().isNotEmpty) {
          commentsToDisplay.add(
            _CommentPreviewData(
              name: name,
              text: c.content.trim(),
              avatar: c.profilePhotoUrl,
            ),
          );
        }
      }
    } else if (item.previewCommentText != null &&
        item.previewCommentText!.trim().isNotEmpty) {
      final name =
          (item.previewCommentUser != null &&
              item.previewCommentUser!.trim().isNotEmpty)
          ? item.previewCommentUser!.trim()
          : 'Member';
      commentsToDisplay.add(
        _CommentPreviewData(
          name: name,
          text: item.previewCommentText!.trim(),
          avatar: null,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Likes Preview (Instagram style: "Liked by [User] and [X] others") ──
        if (likesCount > 0) ...[
          GestureDetector(
            onTap: onLikesCountTap,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (likerAvatar != null && likerAvatar.isNotEmpty) ...[
                  ClipOval(
                    child: AppAvatar(
                      imageUrl: likerAvatar,
                      size: 16,
                      name: likerName ?? 'User',
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (likerName != null && likerName.isNotEmpty) ...[
                          TextSpan(
                            text: 'Liked by ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: primaryTextColor,
                            ),
                          ),
                          TextSpan(
                            text: likerName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryTextColor,
                            ),
                          ),
                          if (likesCount > 1) ...[
                            TextSpan(
                              text: ' and ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: primaryTextColor,
                              ),
                            ),
                            TextSpan(
                              text:
                                  '${likesCount - 1} ${likesCount - 1 == 1 ? "other" : "others"}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: primaryTextColor,
                              ),
                            ),
                          ],
                        ] else ...[
                          TextSpan(
                            text:
                                '$likesCount ${likesCount == 1 ? "like" : "likes"}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryTextColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],

        // Show one compact comment preview. The link below opens the full list.
        if (commentsToDisplay.isNotEmpty) ...[
          for (final comment in commentsToDisplay)
            GestureDetector(
              onTap: onCommentTap,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (comment.avatar != null &&
                        comment.avatar!.isNotEmpty) ...[
                      ClipOval(
                        child: AppAvatar(
                          imageUrl: comment.avatar,
                          size: 16,
                          name: comment.name,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: comment.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: primaryTextColor,
                              ),
                            ),
                            TextSpan(
                              text: ' ${comment.text}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: primaryTextColor,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],

        // ── View all comments action ──
        if (commentsCount > 1) ...[
          GestureDetector(
            onTap: onCommentTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 3),
              child: Text(
                'View all $commentsCount comments',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: textSecondary,
                ),
              ),
            ),
          ),
        ] else if (commentsCount == 1 && commentsToDisplay.isEmpty) ...[
          GestureDetector(
            onTap: onCommentTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 3),
              child: Text(
                'View 1 comment',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: textSecondary,
                ),
              ),
            ),
          ),
        ],

        // ── Subtle Quick Comment Trigger ──
        const SizedBox(height: 2),
        _buildAddCommentRow(context),
      ],
    );
  }

  Widget _buildAddCommentRow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    String? myPhoto;
    try {
      myPhoto = context.read<ProfileBloc>().state.profile?.profilePhotoUrl;
    } catch (_) {}

    return GestureDetector(
      onTap: onCommentTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(top: 3, bottom: 2),
        child: Row(
          children: [
            ClipOval(
              child: AppAvatar(imageUrl: myPhoto, size: 16, name: 'You'),
            ),
            const SizedBox(width: 8),
            Text(
              'Add a comment...',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: textSecondary.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentPreviewData {
  final String name;
  final String text;
  final String? avatar;

  const _CommentPreviewData({
    required this.name,
    required this.text,
    this.avatar,
  });
}
