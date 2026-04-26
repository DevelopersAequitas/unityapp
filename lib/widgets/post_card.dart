import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/widgets/optimized_video_player.dart';

import 'package:unity/widgets/animated_rank_avatar.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  final VoidCallback? onDelete;
  final String? currentUserId;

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
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with TickerProviderStateMixin {
  bool _isContentExpanded = false;
  bool _showHeartAnimation = false;
  late AnimationController _heartAnimController;
  late Animation<double> _heartScaleAnimation;
  late Animation<double> _heartOpacityAnimation;

  @override
  void initState() {
    super.initState();
    _heartAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _heartScaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _heartAnimController, curve: Curves.elasticOut),
    );
    _heartOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _heartAnimController,
        curve: const Interval(0.5, 1.0),
      ),
    );
  }

  @override
  void dispose() {
    _heartAnimController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (!widget.post.isLiked) {
      widget.onLike();
    }
    setState(() {
      _showHeartAnimation = true;
    });
    _heartAnimController.forward(from: 0.0).then((_) {
      if (mounted) {
        setState(() {
          _showHeartAnimation = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with profile and name - with padding
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    final isOwnProfile =
                        widget.currentUserId == widget.post.userId;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MemberProfileScreen(memberId: widget.post.userId),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(AppAvatarSizes.medium),
                  child: AnimatedRankAvatar(
                    avatarUrl: widget.post.userAvatar,
                    userName: widget.post.userName,
                    medalRank: widget.post.medalRank,
                    size: AppAvatarSizes.getDiameter(AppAvatarSizes.medium),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      final isOwnProfile =
                          widget.currentUserId == widget.post.userId;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              MemberProfileScreen(memberId: widget.post.userId),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.post.userName,
                          style: AppTypography.listTitle.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.headingtext,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          widget.post.timeAgo,
                          style: AppTypography.caption.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  itemBuilder: (context) {
                    final isOwnPost =
                        widget.currentUserId != null &&
                        widget.post.userId == widget.currentUserId;

                    final items = <PopupMenuEntry<String>>[];

                    if (isOwnPost && widget.onDelete != null) {
                      items.add(
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Only show report and block options if it's NOT the user's own post
                    if (!isOwnPost) {
                      items.add(
                        const PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(Icons.flag_outlined, size: 20),
                              SizedBox(width: 8),
                              Text('Report'),
                            ],
                          ),
                        ),
                      );
                      items.add(
                        const PopupMenuItem(
                          value: 'block',
                          child: Row(
                            children: [
                              Icon(Icons.block, size: 20, color: Colors.red),
                              SizedBox(width: 8),
                              Text(
                                'Block User',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return items;
                  },
                  onSelected: (value) {
                    if (value == 'report') {
                      widget.onReport();
                    } else if (value == 'block') {
                      widget.onBlock();
                    } else if (value == 'delete' && widget.onDelete != null) {
                      _showDeleteConfirmation(context);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Post content - with padding
          if (widget.post.content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildExpandableClickableText(widget.post.content),
            ),
          if (widget.post.content.isNotEmpty) const SizedBox(height: 12),

          // Media content - Full width, no padding
          if (widget.post.type == PostType.image &&
              widget.post.imageUrl != null)
            Stack(
              children: [
                GestureDetector(
                  onDoubleTap: _handleDoubleTap,
                  child: _buildImageMedia(widget.post.imageUrl!, screenWidth),
                ),
                if (_showHeartAnimation)
                  Positioned.fill(
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _heartAnimController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _heartScaleAnimation.value,
                            child: Opacity(
                              opacity: _heartOpacityAnimation.value,
                              child: const Icon(
                                Icons.favorite,
                                size: 100,
                                color: Colors.red,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            )
          else if (widget.post.type == PostType.video &&
              widget.post.videoUrl != null)
            Stack(
              children: [
                GestureDetector(
                  onDoubleTap: _handleDoubleTap,
                  child: _buildVideoMedia(),
                ),
                if (_showHeartAnimation)
                  Positioned.fill(
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _heartAnimController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _heartScaleAnimation.value,
                            child: Opacity(
                              opacity: _heartOpacityAnimation.value,
                              child: const Icon(
                                Icons.favorite,
                                size: 100,
                                color: Colors.red,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            )
          else if (widget.post.type == PostType.link &&
              widget.post.linkPreview != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildLinkPreview(widget.post.linkPreview!),
            ),

          const SizedBox(height: 12),

          // Engagement stats - with padding
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${widget.post.likes} Likes',
                  style: AppTypography.labelMedium.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '${widget.post.comments} Comments',
                  style: AppTypography.labelMedium.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons - with padding
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildLikeButton(),
                _buildActionButton(
                  icon: Icons.comment_outlined,
                  label: 'Comment',
                  isActive: false,
                  onTap: widget.onComment,
                ),
                _buildActionButton(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  isActive: false,
                  onTap: widget.onShare,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageMedia(String imageUrl, double screenWidth) {
    final isNetworkImage =
        imageUrl.startsWith('http://') || imageUrl.startsWith('https://');
    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: SizedBox(
        width: double.infinity,
        child: isNetworkImage
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                errorWidget: (context, url, error) {
                  return Container(
                    width: double.infinity,
                    color: Colors.grey.shade200,
                    height: screenWidth * 0.75,
                    child: const Center(
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  );
                },
                placeholder: (context, url) {
                  return Container(
                    width: double.infinity,
                    color: Colors.grey.shade200,
                    height: screenWidth * 0.75,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
              )
            : Image.asset(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    color: Colors.grey.shade200,
                    height: screenWidth * 0.75,
                    child: const Center(
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildVideoMedia() {
    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: SizedBox(
        width: double.infinity,
        child: OptimizedVideoPlayer(
          videoUrl: widget.post.videoUrl!,
          autoPlay: true,
          loop: true,
          // Start with audio enabled when the user taps.
          startMuted: false,
        ),
      ),
    );
  }

  Future<void> _openLink(String url) async {
    try {
      String urlString = url.trim();

      // Ensure URL has a protocol
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }

      final uri = Uri.parse(urlString);

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Could not open link: $url')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open link: $url')));
      }
    }
  }

  Widget _buildClickableText(String text) {
    // Regex to detect URLs
    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );

    final matches = urlRegex.allMatches(text);
    if (matches.isEmpty) {
      // No URLs found, return regular text
      return Text(
        text,
        style: AppTypography.bodySmall.copyWith(color: AppColor.headingtext),
      );
    }

    // Build TextSpans with clickable URLs
    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in matches) {
      // Add text before the URL
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: text.substring(lastEnd, match.start),
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.headingtext,
            ),
          ),
        );
      }

      // Add clickable URL
      final url = match.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.blue,
            decoration: TextDecoration.underline,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _openLink(url),
        ),
      );

      lastEnd = match.end;
    }

    // Add remaining text after the last URL
    if (lastEnd < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(lastEnd),
          style: AppTypography.bodySmall.copyWith(color: AppColor.headingtext),
        ),
      );
    }

    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildExpandableClickableText(String text) {
    const collapsedMaxLines = 5;

    // Regex to detect URLs
    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );

    final matches = urlRegex.allMatches(text);
    final spans = <TextSpan>[];

    if (matches.isEmpty) {
      spans.add(
        TextSpan(
          text: text,
          style: AppTypography.bodySmall.copyWith(color: AppColor.headingtext),
        ),
      );
    } else {
      int lastEnd = 0;
      for (final match in matches) {
        if (match.start > lastEnd) {
          spans.add(
            TextSpan(
              text: text.substring(lastEnd, match.start),
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.headingtext,
              ),
            ),
          );
        }

        final url = match.group(0)!;
        spans.add(
          TextSpan(
            text: url,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => _openLink(url),
          ),
        );

        lastEnd = match.end;
      }

      if (lastEnd < text.length) {
        spans.add(
          TextSpan(
            text: text.substring(lastEnd),
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.headingtext,
            ),
          ),
        );
      }
    }

    final rootSpan = TextSpan(children: spans);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: rootSpan,
          maxLines: collapsedMaxLines,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: constraints.maxWidth);

        final exceeds = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: rootSpan,
              maxLines: _isContentExpanded ? null : collapsedMaxLines,
              overflow: _isContentExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
            ),
            if (exceeds) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () {
                  setState(() {
                    _isContentExpanded = !_isContentExpanded;
                  });
                },
                child: Text(
                  _isContentExpanded ? 'Hide' : 'Read more',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildLinkPreview(LinkPreview linkPreview) {
    return InkWell(
      onTap: () => _openLink(linkPreview.url),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            if (linkPreview.imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
                child:
                    linkPreview.imageUrl!.startsWith('http://') ||
                        linkPreview.imageUrl!.startsWith('https://')
                    ? CachedNetworkImage(
                        imageUrl: linkPreview.imageUrl!,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) {
                          return Container(
                            width: 100,
                            height: 100,
                            color: Colors.grey.shade200,
                            child: const Icon(
                              Icons.broken_image,
                              color: Colors.grey,
                            ),
                          );
                        },
                      )
                    : Image.asset(
                        linkPreview.imageUrl!,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (linkPreview.siteName != null)
                      Text(
                        linkPreview.siteName!.toUpperCase(),
                        style: AppTypography.captionSmall.copyWith(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      linkPreview.title,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColor.headingtext,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLikeButton() {
    final isLiked = widget.post.isLiked;

    return InkWell(
      onTap: widget.onLike,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Icon(
              isLiked ? Icons.favorite : Icons.favorite_border,
              size: 24,
              color: isLiked ? Colors.red : Colors.grey.shade700,
            ),
            const SizedBox(width: 6),
            Text(
              'Like',
              style: AppTypography.labelMedium.copyWith(
                color: isLiked ? Colors.red : Colors.grey.shade700,
                fontWeight: isLiked ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            icon,
            color: isActive
                ? AppColor.buttonbackgroundcolor
                : Colors.grey.shade700,
            size: 20,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: isActive
                  ? AppColor.buttonbackgroundcolor
                  : Colors.grey.shade700,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete Post'),
          content: const Text(
            'Are you sure you want to delete this post? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (widget.onDelete != null) {
                  widget.onDelete!();
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
