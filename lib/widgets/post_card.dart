import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:video_player/video_player.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onReport;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onReport,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isVideoPlaying = false;
  
  // Like animation
  late AnimationController _likeAnimationController;
  late Animation<double> _likeScaleAnimation;
  late Animation<Color?> _likeColorAnimation;
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.post.isLiked;
    
    // Initialize like animation
    _likeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _likeScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.3)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.3, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_likeAnimationController);
    
    _likeColorAnimation = ColorTween(
      begin: Colors.grey.shade700,
      end: AppColor.buttonbackgroundcolor,
    ).animate(CurvedAnimation(
      parent: _likeAnimationController,
      curve: Curves.easeInOut,
    ));
    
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
      _videoController!.play();
      
      // Listen to video state changes
      _videoController!.addListener(_videoListener);
      
      setState(() {
        _isVideoInitialized = true;
        _isVideoPlaying = true;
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

  void _videoListener() {
    if (_videoController != null && mounted) {
      setState(() {
        _isVideoPlaying = _videoController!.value.isPlaying;
      });
    }
  }

  void _toggleVideoPlayPause() {
    if (_videoController != null && _isVideoInitialized) {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
      } else {
        _videoController!.play();
      }
    }
  }

  @override
  void didUpdateWidget(PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Always sync like state with the post from BLoC state
    // This ensures the UI reflects the actual state from the server
    if (oldWidget.post.id == widget.post.id) {
      _isLiked = widget.post.isLiked;
    }
  }

  @override
  void dispose() {
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    _likeAnimationController.dispose();
    super.dispose();
  }
  
  void _handleLikeTap() {
    final wasLiked = widget.post.isLiked;
    
    // Trigger animation only when liking (not unliking)
    if (!wasLiked) {
      _likeAnimationController.forward().then((_) {
        _likeAnimationController.reverse();
      });
    }
    
    // Update local state for immediate visual feedback
    setState(() {
      _isLiked = !wasLiked;
    });
    
    // Call the parent's onLike callback which updates BLoC state
    widget.onLike();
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
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: widget.post.userAvatar.startsWith('http://') ||
                          widget.post.userAvatar.startsWith('https://')
                      ? NetworkImage(widget.post.userAvatar)
                      : (widget.post.userAvatar.startsWith('assets/')
                          ? AssetImage(widget.post.userAvatar)
                          : const AssetImage('assets/peersuser.png')) as ImageProvider,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post.userName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColor.headingtext,
                        ),
                      ),
                      Text(
                        widget.post.timeAgo,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('Report'),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'report') {
                      widget.onReport();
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
              child: Text(
                widget.post.content,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColor.headingtext,
                  height: 1.4,
                ),
              ),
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
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '${widget.post.comments} Comments',
                  style: TextStyle(
                    fontSize: 13,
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
                onTap: _toggleVideoPlayPause,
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
              )
            else if (!_isVideoPlaying)
              // Show play icon only when video is paused (user tapped to pause)
              GestureDetector(
                onTap: _toggleVideoPlayPause,
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Center(
                    child: Icon(
                      Icons.play_circle_outline,
                      color: Colors.white,
                      size: 60,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkPreview(LinkPreview linkPreview) {
    return Container(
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
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    linkPreview.title,
                    style: const TextStyle(
                      fontSize: 14,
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
    );
  }

  Widget _buildLikeButton() {
    // Use the post's like state from BLoC, not local state
    // This ensures consistency with the server state
    final isLiked = widget.post.isLiked;
    
    return AnimatedBuilder(
      animation: _likeAnimationController,
      builder: (context, child) {
        // Determine icon color - use blue when liked, grey when not
        final iconColor = isLiked 
            ? AppColor.buttonbackgroundcolor 
            : Colors.grey.shade700;
        
        return InkWell(
          onTap: _handleLikeTap,
          // Single tap to toggle like/unlike - no double-tap needed
          child: Row(
            children: [
              Transform.scale(
                scale: _likeScaleAnimation.value,
                child: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Like',
                style: TextStyle(
                  fontSize: 13,
                  color: iconColor,
                  fontWeight: isLiked ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      },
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
            style: TextStyle(
              fontSize: 13,
              color: isActive ? AppColor.buttonbackgroundcolor : Colors.grey.shade700,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
