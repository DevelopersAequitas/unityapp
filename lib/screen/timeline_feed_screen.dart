import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';

class TimelineFeedScreen extends StatefulWidget {
  final bool showOnlyVideos;
  final String? title;

  const TimelineFeedScreen({
    super.key,
    this.showOnlyVideos = false,
    this.title,
  });

  @override
  State<TimelineFeedScreen> createState() => _TimelineFeedScreenState();
}

class _TimelineFeedScreenState extends State<TimelineFeedScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentIndex = 0; // For bottom navigation
  String? _currentUserId;
  final ApiService _apiService = ApiService();

  /// Fetch available report reasons from the API.
  ///
  /// API Endpoint: GET /posts/report-reasons
  Future<List<Map<String, dynamic>>> _fetchReportReasons() async {
    try {
      final response =
          await _apiService.get('/posts/report-reasons', requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final root = data is Map<String, dynamic> ? (data['data'] ?? data) : data;
        final items = (root is Map<String, dynamic> ? root['items'] : null)
                as List<dynamic>? ??
            [];

        final list = items
            .whereType<Map<String, dynamic>>()
            .toList(growable: true);
        list.sort((a, b) {
          final orderA = a['sort_order'] as int? ?? 0;
          final orderB = b['sort_order'] as int? ?? 0;
          return orderA.compareTo(orderB);
        });
        return list;
      } else {
        throw Exception(_apiService.extractErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to load report reasons');
    }
  }

  @override
  void initState() {
    super.initState();
    // Fetch posts using BLoC
    context.read<PostFeedBloc>().add(const FetchPostsEvent());
    
    // Get current user ID to hide report option for own posts
    _getCurrentUserId();
    
    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  /// Get current user ID from auth/me endpoint
  Future<void> _getCurrentUserId() async {
    try {
      final response = await _apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data'] ?? data;
        if (mounted) {
          setState(() {
            _currentUserId = userData['id']?.toString();
          });
        }
      }
    } catch (e) {
      // If fails, leave as null
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent * 0.8) {
      // Load more when user scrolls to 80% of the list
      final state = context.read<PostFeedBloc>().state;
      if (state is PostFeedLoaded && state.hasMore && !state.isLoadingMore) {
        context.read<PostFeedBloc>().add(const LoadMorePostsEvent());
      }
    }
  }

  Future<void> _handleLike(PostModel post) async {
    // Dispatch ToggleLikeEvent to BLoC for optimistic update
    context.read<PostFeedBloc>().add(
      ToggleLikeEvent(
        postId: post.id,
        isLiked: post.isLiked,
      ),
    );
  }

  Future<void> _handleComment(PostModel post) async {
    final updatedPost = await showModalBottomSheet<PostModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentBottomSheet(post: post),
    );

    // Immediately update the post with new comment count
    if (updatedPost != null && updatedPost.comments != post.comments) {
      // Refresh posts to get updated comment count and any new comments
      context.read<PostFeedBloc>().add(const RefreshPostsEvent());
    }
  }

  /// Returns a non-zero Rect for iOS share sheet origin (required on iPad/iPhone).
  Rect? _sharePositionOrigin() {
    if (!Platform.isIOS || !mounted) return null;
    final size = MediaQuery.sizeOf(context);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 100,
      height: 100,
    );
  }

  Future<void> _handleShare(PostModel post) async {
    try {
      final sharePositionOrigin = _sharePositionOrigin();

      // Build share text using post content and optional link
      final buffer = StringBuffer();

      if (post.content.isNotEmpty) {
        buffer.writeln(post.content);
        buffer.writeln();
      }

      // If the post has a link preview, prefer sharing that URL
      if (post.linkPreview != null && post.linkPreview!.url.isNotEmpty) {
        buffer.writeln(post.linkPreview!.url);
      }

      final shareText = buffer.toString().trim().isNotEmpty
          ? buffer.toString().trim()
          : 'Check out this post from ${post.userName}';

      // If post has an image, share both text and image
      if (post.imageUrl != null && post.imageUrl!.isNotEmpty) {
        final imageUrl = post.imageUrl!;
        
        // Check if it's a network image
        if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
          // Download and share image with text
          try {
            final response = await http.get(Uri.parse(imageUrl));
            if (response.statusCode == 200) {
              final bytes = response.bodyBytes;
              final tempDir = await getTemporaryDirectory();
              final file = File('${tempDir.path}/share_image_${DateTime.now().millisecondsSinceEpoch}.jpg');
              await file.writeAsBytes(bytes);
              
              await Share.shareXFiles(
                [XFile(file.path)],
                text: shareText,
                subject: 'Post from ${post.userName}',
                sharePositionOrigin: sharePositionOrigin,
              );
              
              // Clean up temporary file after a delay
              Future.delayed(const Duration(seconds: 5), () {
                try {
                  if (file.existsSync()) {
                    file.deleteSync();
                  }
                } catch (e) {
                  // Ignore cleanup errors
                }
              });
              
              return;
            }
          } catch (e) {
            // If image download fails, fall back to text-only share
            print('Error downloading image for share: $e');
          }
        }
      }
      
      // Fallback to text-only share
      await Share.share(
        shareText,
        subject: 'Post from ${post.userName}',
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      // Handle any errors gracefully
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing post: $e')),
        );
      }
    }
  }

  void _handleReport(PostModel post) {
    final TextEditingController detailsController = TextEditingController();
    int? selectedReasonId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchReportReasons(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.all(24),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Unable to load report reasons.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColor.headingtext,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            }

            final reasons = snapshot.data!;

            return StatefulBuilder(
              builder: (context, setModalState) => Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Report Post',
                          style: AppTypography.h2.copyWith(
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
                    Text(
                      'Why are you reporting this? Your feedback is important to us.',
                      style: AppTypography.bodySmall.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Dynamic radio buttons from API
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: reasons.map((reason) {
                            final id = reason['id'];
                            final title =
                                (reason['title'] ?? '').toString().trim();
                            if (id == null || title.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return RadioListTile<int>(
                              title: Text(title),
                              value: id as int,
                              groupValue: selectedReasonId,
                              onChanged: (value) {
                                setModalState(() {
                                  selectedReasonId = value;
                                });
                              },
                              activeColor: AppColor.buttonbackgroundcolor,
                              contentPadding: EdgeInsets.zero,
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Details input
                    TextField(
                      controller: detailsController,
                      maxLines: 3,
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
                          borderSide: BorderSide(
                            color: AppColor.buttonbackgroundcolor,
                          ),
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
                        onPressed: () async {
                          if (selectedReasonId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please select a reason to continue.',
                                ),
                              ),
                            );
                            return;
                          }

                          try {
                            final response = await _apiService.post(
                              '/posts/${post.id}/report',
                              body: {'reason_id': selectedReasonId},
                              requiresAuth: true,
                            );

                            if (!mounted) return;

                            if (response.statusCode == 200 ||
                                response.statusCode == 201) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Report submitted. Thank you!'),
                                ),
                              );
                            } else {
                              final message =
                                  _apiService.extractErrorMessage(response);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                            }
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Failed to submit report. Please try again.',
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Submit Report',
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
          MaterialPageRoute(
            builder: (context) => const MyConnectionsScreen(
              showOnlyConnections: true,
              bottomNavIndex: 1, // Highlight My Peers tab
            ),
          ),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyActivityScreen()),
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

  Widget _buildShimmerLoader() {
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 80),
          children: [
            // Top circular avatars section
            _buildTopAvatarsShimmer(),
            const SizedBox(height: 24),
            // First content block
            _buildContentBlockShimmer(),
            const SizedBox(height: 24),
            // Second content block
            _buildContentBlockShimmer(),
          ],
        ),
        // Floating Action Button
        Positioned(
          bottom: 20,
          right: 20,
          child: ShimmerContainer(
            width: 56,
            height: 56,
            borderRadius: 28,
            color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
          ),
        ),
      ],
    );
  }

  Widget _buildTopAvatarsShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(5, (index) {
          return ShimmerContainer(
            width: 64,
            height: 64,
            borderRadius: 32,
          );
        }),
      ),
    );
  }

  Widget _buildContentBlockShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Large rounded content block
          ShimmerContainer(
            width: double.infinity,
            height: 220,
            borderRadius: 16,
          ),
          const SizedBox(height: 16),
          // First text line
          ShimmerContainer(
            width: double.infinity,
            height: 14,
            borderRadius: 7,
          ),
          const SizedBox(height: 12),
          // Second text line
          ShimmerContainer(
            width: 220,
            height: 14,
            borderRadius: 7,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade50,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: AppColor.headingtext,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title ?? 'Timeline',
          style: AppTypography.h3.copyWith(
            color: AppColor.headingtext,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: BlocConsumer<PostFeedBloc, PostFeedState>(
        listener: (context, state) {
          if (state is PostFeedError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is PostFeedLoading) {
            return _buildShimmerLoader();
          } else if (state is PostFeedLoaded) {
            // Optionally filter to only video posts for the "Videos" view
            final List<PostModel> visiblePosts = widget.showOnlyVideos
                ? state.posts
                    .where((post) =>
                        post.type == PostType.video || post.videoUrl != null)
                    .toList()
                : state.posts;

            if (visiblePosts.isEmpty) {
              return RefreshIndicator(
                onRefresh: () async {
                  context.read<PostFeedBloc>().add(const RefreshPostsEvent());
                },
                child: ListView(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: Center(
                        child: Text(
                          widget.showOnlyVideos
                              ? 'No Videos Yet.'
                              : 'No Posts Yet.',
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<PostFeedBloc>().add(const RefreshPostsEvent());
              },
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(bottom: 16),
                itemCount:
                    visiblePosts.length + (state.isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == visiblePosts.length) {
                    // Loading indicator for pagination
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final post = visiblePosts[index];
                  return PostCard(
                    post: post,
                    onLike: () => _handleLike(post),
                    onComment: () => _handleComment(post),
                    onShare: () => _handleShare(post),
                    onReport: () => _handleReport(post),
                    currentUserId: _currentUserId,
                  );
                },
              ),
            );
          } else if (state is PostFeedError) {
            return RefreshIndicator(
              onRefresh: () async {
                context.read<PostFeedBloc>().add(const FetchPostsEvent());
              },
              child: ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            state.message,
                            style: AppTypography.bodyLarge.copyWith(
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              context.read<PostFeedBloc>().add(const FetchPostsEvent());
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return _buildShimmerLoader();
        },
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
