import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/screen/member_profile_screen.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onReport;
  final VoidCallback? onDelete;
  final String? currentUserId;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onReport,
    this.onDelete,
    this.currentUserId,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isMuted = true;

  @override
  void initState() {
    super.initState();
    
    if (widget.post.type == PostType.video && widget.post.videoUrl != null) {
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    try {
      // Check if videoUrl is a network URL or asset path
      if (widget.post.videoUrl!.startsWith('http://') ||
          widget.post.videoUrl!.startsWith('https://')) {
        _videoController = VideoPlayerController.networkUrl(
          Uri.parse(widget.post.videoUrl!),
        );
      } else {
        // For asset videos - fallback to image thumbnail if asset video fails
        // In production, use actual video assets
        setState(() {
          _isVideoInitialized = false;
        });
        return;
      }
      
      await _videoController!.initialize();
      _videoController!.setLooping(true);
      // Start muted by default for autoplay videos
      await _videoController!.setVolume(0.0);
      _videoController!.play();
      
      setState(() {
        _isVideoInitialized = true;
      });
    } catch (e) {
      // If video fails to load, fall back to image thumbnail
      if (_videoController != null) {
        await _videoController!.dispose();
        _videoController = null;
      }
      setState(() {
        _isVideoInitialized = false;
      });
    }
  }

  Future<void> _toggleVideoMute() async {
    if (_videoController == null || !_isVideoInitialized) return;

    final newMuted = !_isMuted;
    setState(() {
      _isMuted = newMuted;
    });

    // 0 = muted, 1 = full volume
    await _videoController!.setVolume(newMuted ? 0.0 : 1.0);
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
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
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MemberProfileScreen(memberId: widget.post.userId),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(AppAvatarSizes.medium),
                  child: CircleAvatar(
                    radius: AppAvatarSizes.medium,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: widget.post.userAvatar.startsWith('http://') ||
                            widget.post.userAvatar.startsWith('https://')
                        ? NetworkImage(widget.post.userAvatar)
                        : (widget.post.userAvatar.startsWith('assets/')
                            ? AssetImage(widget.post.userAvatar)
                            : const AssetImage('assets/peersuser.png')) as ImageProvider,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MemberProfileScreen(memberId: widget.post.userId),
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
                    final isOwnPost = widget.currentUserId != null && 
                                     widget.post.userId == widget.currentUserId;
                    
                    final items = <PopupMenuEntry<String>>[];
                    
                    if (isOwnPost && widget.onDelete != null) {
                      items.add(
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, color: Colors.red, size: 20),
                              SizedBox(width: 8),
                              Text('Delete', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      );
                    }
                    
                    // Only show report option if it's NOT the user's own post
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
                    }
                    
                    return items;
                  },
                  onSelected: (value) {
                    if (value == 'report') {
                      widget.onReport();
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
              child: _buildClickableText(widget.post.content),
            ),
          if (widget.post.content.isNotEmpty) const SizedBox(height: 12),

          // Media content - Full width, no padding
          if (widget.post.type == PostType.image && widget.post.imageUrl != null)
            _buildImageMedia(widget.post.imageUrl!, screenWidth)
          else if (widget.post.type == PostType.video && widget.post.videoUrl != null)
            _buildVideoMedia(screenWidth)
          else if (widget.post.type == PostType.link && widget.post.linkPreview != null)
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
    return SizedBox(
      width: double.infinity,
      child: isNetworkImage
          ? Image.network(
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
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: double.infinity,
                  color: Colors.grey.shade200,
                  height: screenWidth * 0.75,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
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
    );
  }

  Widget _buildVideoMedia(double screenWidth) {
    final aspect =
        _videoController != null && _isVideoInitialized && _videoController!.value.aspectRatio > 0
            ? _videoController!.value.aspectRatio
            : 16 / 9;

    return SizedBox(
      width: double.infinity,
      child: AspectRatio(
        aspectRatio: aspect,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video player or thumbnail
            if (_isVideoInitialized && _videoController != null)
              GestureDetector(
                // Tap anywhere on the video to toggle mute/unmute
                onTap: () {
                  _toggleVideoMute();
                },
                behavior: HitTestBehavior.opaque,
                child: VideoPlayer(_videoController!),
              )
            else
              // Fallback to image thumbnail while video loads or if video fails
              widget.post.videoUrl!.startsWith('http://') ||
                      widget.post.videoUrl!.startsWith('https://')
                  ? Image.network(
                      widget.post.videoUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                        );
                      },
                    )
                  : Image.asset(
                      widget.post.videoUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
            // Show loading indicator only when video is not initialized
            if (!_isVideoInitialized)
              Container(
                color: Colors.black.withOpacity(0.1),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              ),
            // Volume icon overlay to indicate muted/unmuted state
            if (_isVideoInitialized)
              Positioned(
                right: 8,
                bottom: 8,
                child: GestureDetector(
                  onTap: () {
                    _toggleVideoMute();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isMuted ? Icons.volume_off : Icons.volume_up,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLink(String url) async {
    try {
      String urlString = url.trim();
      
      // Ensure URL has a protocol
      if (!urlString.startsWith('http://') && !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      
      final uri = Uri.parse(urlString);
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open link: $url')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $url')),
        );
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
        style: AppTypography.bodySmall.copyWith(
          color: AppColor.headingtext,
        ),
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
            color: AppColor.headingtext,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _openLink(url),
        ),
      );

      lastEnd = match.end;
    }

    // Add remaining text after the last URL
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

    return RichText(
      text: TextSpan(children: spans),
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
                child: linkPreview.imageUrl!.startsWith('http://') || linkPreview.imageUrl!.startsWith('https://')
                    ? Image.network(
                        linkPreview.imageUrl!,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 100,
                            height: 100,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image, color: Colors.grey),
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
            color: isActive ? AppColor.buttonbackgroundcolor : Colors.grey.shade700,
            size: 20,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: isActive ? AppColor.buttonbackgroundcolor : Colors.grey.shade700,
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
          content: const Text('Are you sure you want to delete this post? This action cannot be undone.'),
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
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
