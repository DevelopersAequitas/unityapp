import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/services/post_service.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  int _currentIndex = 1; // Feed is at index 1
  final List<PostModel> _posts = [];
  final PostService _postService = PostService();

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
        // Already on feed screen
        break;
      case 2:
        // Create post
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        ).then((_) {
          // Refresh posts after creating new one
          _loadPosts();
        });
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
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
          likes: newIsLiked ? post.likes + 1 : (post.likes > 0 ? post.likes - 1 : 0),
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
            final likeCount = result['like_count'] as int? ?? _posts[index].likes;
            _posts[index] = _posts[index].copyWith(
              likes: likeCount,
            );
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
            const Text(
              'Share Post',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColor.buttonbackgroundcolor,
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied!')),
                  );
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.link, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Copy Link ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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
                  side: BorderSide(color: AppColor.buttonbackgroundcolor.withOpacity(0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: TextStyle(
                    color: AppColor.buttonbackgroundcolor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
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
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleReport(PostModel post) {
    String? selectedReason;
    final TextEditingController detailsController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Report Post',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColor.headingtext,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Why are you reporting this? Your feedback is important to us.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),
              // Radio buttons
              _buildReportOption(
                'Spam or Misleading',
                selectedReason,
                (value) => setModalState(() => selectedReason = value),
              ),
              _buildReportOption(
                'Harassment or Hate Speech',
                selectedReason,
                (value) => setModalState(() => selectedReason = value),
              ),
              _buildReportOption(
                'Inappropriate Content',
                selectedReason,
                (value) => setModalState(() => selectedReason = value),
              ),
              _buildReportOption(
                'Violence or Self-Harm',
                selectedReason,
                (value) => setModalState(() => selectedReason = value),
              ),
              _buildReportOption(
                'Something Else',
                selectedReason,
                (value) => setModalState(() => selectedReason = value),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: detailsController,
                maxLines: 3,
                decoration:InputDecoration(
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
                    borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
                  ),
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
                      const SnackBar(content: Text('Report submitted. Thank you!')),
                    );
                  },
                  child: const Text(
                    'Submit Report',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportOption(
    String label,
    String? selectedValue,
    Function(String?) onChanged,
  ) {
    return RadioListTile<String>(
      title: Text(label),
      value: label,
      groupValue: selectedValue,
      onChanged: onChanged,
      activeColor: AppColor.buttonbackgroundcolor,
      contentPadding: EdgeInsets.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade50,
        elevation: 0,
        leading: Row(
          children: [
            const SizedBox(width: 8),
            Image.asset(
              'assets/unity.png',
              width: 32,
              height: 32,
            ),
            const SizedBox(width: 8),
            const Text(
              'CommunityFeed',
              style: TextStyle(
                color: AppColor.headingtext,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        leadingWidth: 200,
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
            ? const Center(
                child: Text('No Posts Yet. Create One!'),
              )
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
                  );
                },
              ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}

