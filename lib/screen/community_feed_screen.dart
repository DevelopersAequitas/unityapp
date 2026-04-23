import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/services/peer_service.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  int _currentIndex = 1; // Feed is at index 1
  final List<PostModel> _posts = [];
  final PostService _postService = PostService();
  final PeerService _peerService = PeerService();

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  void _loadPosts() {
    // Sample posts matching the design
    setState(() {
      _posts.addAll([
        PostModel(
          id: '1',
          userId: 'sarah_day',
          userName: 'Sarah Day',
          userAvatar: 'assets/unity.png',
          content:
              'Just finished a hike at the national park this morning. The views were absolutely breathtaking! Highly recommend it for a weekend activity. ✨',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          type: PostType.image,
          imageUrl: 'assets/unity.png', // Placeholder
          likes: 0,
          comments: 5,
          isLiked: false,
        ),
        PostModel(
          id: '2',
          userId: 'alex_ron',
          userName: 'Alex Ron',
          userAvatar: 'assets/unity.png',
          content:
              'Check out this great video about our community\'s latest project! Let me know what you think in the comments below.',
          timestamp: DateTime.now().subtract(const Duration(hours: 5)),
          type: PostType.video,
          videoUrl: 'assets/unity.png', // Placeholder
          likes: 0,
          comments: 11,
          isLiked: false,
        ),
        PostModel(
          id: '3',
          userId: 'maya_chen',
          userName: 'Maya Chen',
          userAvatar: 'assets/unity.png',
          content:
              'Found this interesting article on urban gardening. Thought it would be relevant for our community garden initiative!',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          type: PostType.link,
          linkPreview: LinkPreview(
            url: 'https://gardening.com',
            title: '10 Tips for a Thriving Urban Garden',
            siteName: 'GARDENING.COM',
            imageUrl: 'assets/unity.png',
          ),
          likes: 0,
          comments: 15,
          isLiked: false,
        ),
      ]);
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        // Already on feed screen
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LatestUpdatesScreen()),
        );
        break;
    }
  }

  Future<void> _handleLike(PostModel post) async {
    // Optimistically update UI
    setState(() {
      final index = _posts.indexWhere((p) => p.id == post.id);
      if (index != -1) {
        final newIsLiked = !post.isLiked;
        _posts[index] = post.copyWith(
          isLiked: newIsLiked,
          likes: newIsLiked
              ? post.likes + 1
              : (post.likes > 0 ? post.likes - 1 : 0),
        );
      }
    });

    // Call API
    try {
      Map<String, dynamic> result;
      if (!post.isLiked) {
        result = await _postService.likePost(post.id);
      } else {
        result = await _postService.unlikePost(post.id);
      }

      // Update with server response
      if (result['success'] == true && mounted) {
        setState(() {
          final index = _posts.indexWhere((p) => p.id == post.id);
          if (index != -1) {
            final likeCount =
                result['like_count'] as int? ?? _posts[index].likes;
            _posts[index] = _posts[index].copyWith(likes: likeCount);
          }
        });
      } else if (result['success'] != true && mounted) {
        // Revert on error
        setState(() {
          final index = _posts.indexWhere((p) => p.id == post.id);
          if (index != -1) {
            _posts[index] = post; // Restore original
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to update like'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          final index = _posts.indexWhere((p) => p.id == post.id);
          if (index != -1) {
            _posts[index] = post; // Restore original
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleComment(PostModel post) async {
    final updatedPost = await showModalBottomSheet<PostModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentBottomSheet(post: post),
    );

    if (updatedPost != null) {
      setState(() {
        final index = _posts.indexWhere((p) => p.id == post.id);
        if (index != -1) {
          _posts[index] = updatedPost;
        }
      });
    }
  }

  void _handleShare(PostModel post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Share Post',
              style: AppTypography.headingLarge.withColor(
                AppColor.buttonbackgroundcolor,
              ),
            ),
            const SizedBox(height: 24),
            // 2x2 Grid
            Row(
              children: [
                Expanded(
                  child: _buildShareOption(
                    icon: Icons.send,
                    label: 'Send Message',
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Shared to message!')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildShareOption(
                    icon: Icons.add_circle_outline,
                    label: 'Add to Story',
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Added to story!')),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildShareOption(
                    icon: Icons.chat_bubble_outline,
                    label: 'WhatsApp',
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Shared to WhatsApp!')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildShareOption(
                    icon: Icons.camera_alt_outlined,
                    label: 'Instagram',
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Shared to Instagram!')),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Copy Link Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Link copied!')));
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.link, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      'Copy Link ',
                      style: AppTypography.body.semiBold.withColor(
                        Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Close Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(
                    color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: AppTypography.button.withColor(
                    AppColor.buttonbackgroundcolor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColor.buttonbackgroundcolor),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.caption.medium,
            ),
          ],
        ),
      ),
    );
  }

  void _handleReport(PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReportPostDialog(post: post),
    );
  }

  Future<void> _handleBlock(PostModel post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text('Are you sure you want to block ${post.userName}? All their posts will be removed from your feed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColor.error),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _peerService.blockPeer(post.userId);
      if (success) {
        if (mounted) {
          setState(() {
            _posts.removeWhere((p) => p.userId == post.userId);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User blocked successfully')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: Colors.blue.shade50,
        elevation: 0,
        leading: Row(
          children: [
            const SizedBox(width: 8),
            Image.asset('assets/unity.png', width: 32, height: 32),
            const SizedBox(width: 8),
            Text(
              'CommunityFeed',
              style: AppTypography.title.withColor(AppColor.headingtext),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColor.headingtext),
            onPressed: () {
              // Search functionality
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadPosts();
        },
        child: _posts.isEmpty
            ? const Center(child: Text('No Posts Yet. Create One!'))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  return PostCard(
                    post: _posts[index],
                    onLike: () => _handleLike(_posts[index]),
                    onComment: () => _handleComment(_posts[index]),
                    onShare: () => _handleShare(_posts[index]),
                    onReport: () => _handleReport(_posts[index]),
                    onDelete: () {
                      setState(() {
                        _posts.removeAt(index);
                      });
                    },
                    onBlock: () => _handleBlock(_posts[index]),
                    currentUserId: _posts[index].userId,
                  );
                },
              ),
      ),
      // bottomNavigationBar: BottomNavBar(
      //   currentIndex: _currentIndex,
      //   onTap: _onTabTapped,
      // ),
    );
  }
}

/// Dedicated Report Post Dialog Widget
/// This is extracted into its own StatefulWidget to maintain state independently
/// and prevent cursor reset issues when the parent screen rebuilds
class ReportPostDialog extends StatefulWidget {
  final PostModel post;

  const ReportPostDialog({super.key, required this.post});

  @override
  State<ReportPostDialog> createState() => _ReportPostDialogState();
}

class _ReportPostDialogState extends State<ReportPostDialog> {
  late TextEditingController _detailsController;
  late FocusNode _focusNode;
  late ScrollController _scrollController;
  String? _selectedReason;
  final List<String> _reportReasons = [
    'Spam or Misleading',
    'Harassment or Hate Speech',
    'Inappropriate Content',
    'Violence or Self-Harm',
    'Something Else',
  ];

  @override
  void initState() {
    super.initState();
    _detailsController = TextEditingController();
    _focusNode = FocusNode();
    _scrollController = ScrollController();

    // Listen for focus changes to scroll TextField into view
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      // Scroll to show the text field well above the keyboard
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          final maxScroll = _scrollController.position.maxScrollExtent;
          final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

          // Scroll extra to ensure text field is well above keyboard
          final targetScroll = maxScroll + (keyboardHeight * 0.3);

          _scrollController
              .animateTo(
                targetScroll,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
              )
              .catchError((_) {
                // If scroll fails, try jumping directly
                if (_scrollController.hasClients) {
                  _scrollController.jumpTo(maxScroll);
                }
              });
        }
      });
    }
  }

  @override
  void dispose() {
    _detailsController.dispose();
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: _scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 24,
          ),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Report Post',
                  style: AppTypography.headingLarge.withColor(
                    AppColor.headingtext,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Why are you reporting this? Your feedback is important to us.',
              style: AppTypography.body.withColor(Colors.grey),
            ),
            const SizedBox(height: 20),
            // Radio buttons
            ..._reportReasons.map(
              (reason) => _buildReportOption(
                reason,
                (value) => setState(() => _selectedReason = value),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _detailsController,
              focusNode: _focusNode,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: 'Please Provide More Details...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 24),
            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Report submitted. Thank you!'),
                    ),
                  );
                },
                child: Text(
                  'Submit Report',
                  style: AppTypography.button.withColor(Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportOption(String label, Function(String?) onChanged) {
    return RadioListTile<String>(
      title: Text(label),
      value: label,
      groupValue: _selectedReason,
      onChanged: onChanged,
      activeColor: AppColor.buttonbackgroundcolor,
      contentPadding: EdgeInsets.zero,
    );
  }
}
