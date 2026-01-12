
import 'package:flutter/material.dart';       
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// HomeScreen - Protected screen that requires authentication
/// 
/// This screen is wrapped with AuthGuard to ensure only logged-in users can access it.
/// If user is not logged in, they will be redirected to LoginScreen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime? _lastBackPressTime;
  int _currentIndex = 0;
  UserProfile? _profile;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    // Fetch posts using BLoC
    context.read<PostFeedBloc>().add(const FetchPostsEvent());
    // Fetch coins using BLoC
    context.read<CoinBloc>().add(const FetchCoinsEvent());
    
    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);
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

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoadingProfile = true;
    });

    try {
      final result = await _profileService.getProfile();
      
      if (mounted) {
        if (result['success'] == true) {
          final data = result['data'];
          
          // Extract profile data from API response
          Map<String, dynamic> profileData;
          if (data is Map<String, dynamic>) {
            if (data.containsKey('data') && data['data'] is Map) {
              profileData = data['data'] as Map<String, dynamic>;
            } else {
              profileData = data;
            }
          } else {
            profileData = {};
          }

          // Create UserProfile from API data
          setState(() {
            _profile = UserProfile(
              id: profileData['id']?.toString() ?? '1',
              fullName: profileData['display_name']?.toString() ?? 
                       (profileData['first_name'] != null || profileData['last_name'] != null
                           ? '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'.trim()
                           : 'User'),
              username: profileData['username']?.toString() ?? '@user',
              bio: profileData['short_bio']?.toString() ?? 
                   profileData['bio']?.toString() ?? 
                   profileData['about']?.toString() ?? 
                   '',
              avatar: _extractProfilePhotoUrl(profileData),
              location: profileData['location']?.toString(),
              website: profileData['website']?.toString(),
              posts: profileData['posts'] is int ? profileData['posts'] : 
                     (int.tryParse(profileData['posts']?.toString() ?? '0') ?? 0),
              connections: profileData['connections'] is int ? profileData['connections'] : 
                          (int.tryParse(profileData['connections']?.toString() ?? '0') ?? 0),
              badges: profileData['badges'] is int ? profileData['badges'] : 
                     (int.tryParse(profileData['badges']?.toString() ?? '0') ?? 0),
              isOwnProfile: true,
              firstName: profileData['first_name']?.toString(),
              lastName: profileData['last_name']?.toString(),
              companyName: profileData['company_name']?.toString(),
              designation: profileData['designation']?.toString(),
            );
            _isLoadingProfile = false;
          });
        } else {
          // If API call fails, use default profile
          setState(() {
            _profile = UserProfile(
              id: '1',
              fullName: 'User',
              username: '@user',
              bio: '',
              avatar: 'assets/peersuser.png',
              location: null,
              website: null,
              posts: 0,
              connections: 0,
              badges: 0,
              isOwnProfile: true,
            );
            _isLoadingProfile = false;
          });
        }
      }
    } catch (e) {
      // On error, use default profile
      if (mounted) {
        setState(() {
          _profile = UserProfile(
            id: '1',
            fullName: 'User',
            username: '@user',
            bio: '',
            avatar: 'assets/peersuser.png',
            location: null,
            website: null,
            posts: 0,
            connections: 0,
            badges: 0,
            isOwnProfile: true,
          );
          _isLoadingProfile = false;
        });
      }
    }
  }

  /// Extract profile photo URL from API response
  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    // Try to get URL from nested profile_photo object
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      final url = profilePhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }

    // Try direct URL fields
    final url = profileData['profile_photo_url']?.toString() ?? 
                profileData['avatar_url']?.toString() ??
                profileData['avatar']?.toString();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return url;
    }

    // Default fallback
    return 'assets/peersuser.png';
  }


  Future<bool> _onWillPop() async {
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Press Back Again To Exit'),
            duration: Duration(seconds: 2),
            backgroundColor: AppColor.buttonbackgroundcolor,
          ),
        );
        return false;
      }
    } 
    return true;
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

  Future<void> _handleShare(PostModel post) async {
    try {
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
      );
    } catch (e) {
      // Handle any errors gracefully
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing post: $e')),
      );
    }
  }

  Future<void> _rateApp() async {
    try {
      String url;
      if (Platform.isAndroid) {
        url = 'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        // Note: Replace with actual App Store ID when app is published
        url = 'https://apps.apple.com/app/id1234567890';
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rating not available on this platform')),
        );
        return;
      }

      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open app store')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _shareApp() async {
    try {
      const appName = 'Unity App';
      const appDescription = 'Check out this amazing app!';
      String shareText = '$appName\n$appDescription\n\n';
      
      if (Platform.isAndroid) {
        shareText += 'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        // Note: Replace with actual App Store URL when app is published
        shareText += 'https://apps.apple.com/app/id1234567890';
      }

      await Share.share(
        shareText,
        subject: appName,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing app: $e')),
        );
      }
    }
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
                      const SnackBar(content: Text('Report Submitted. Thank You!')),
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

  void _onTabTapped(int index) {
    // Close drawer if it's open before navigation
    try {
      final scaffold = Scaffold.of(context);
      if (scaffold.isDrawerOpen) {
        scaffold.closeDrawer();
        // Wait a frame for drawer to close before navigating
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _performNavigation(index);
          }
        });
        return;
      }
    } catch (e) {
      // If context is not available, proceed with navigation
    }
    
    _performNavigation(index);
  }

  void _performNavigation(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        ).then((_) {
          // Refresh posts after creating a new post
          context.read<PostFeedBloc>().add(const RefreshPostsEvent());
        });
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            SystemNavigator.pop();
          }
        }
      },
      child: BlocListener<CoinBloc, CoinState>(
        listener: (context, state) async {
          // Show notification when coins increase
          if (state is CoinLoaded && state.hasIncreased && state.increaseAmount != null) {
            // Get the latest transaction to determine activity type
            String message = 'Peers Global Coins';
            
            // Try to fetch coin history to get latest activity type
            try {
              final coinService = CoinService();
              final result = await coinService.fetchCoinHistory();
              if (result['success'] == true && result['data'] != null) {
                final data = result['data'] as Map<String, dynamic>;
                final items = data['items'] as List<dynamic>? ?? [];
                if (items.isNotEmpty) {
                  final latestItem = items.first as Map<String, dynamic>;
                  final activityType = latestItem['activity_type']?.toString().toLowerCase() ?? '';
                  if (activityType.contains('business') && activityType.contains('deal')) {
                    message = 'Peers Global Coins for Business Deal';
                  } else if (activityType.contains('p2p') || activityType.contains('meeting')) {
                    message = 'Peers Global Coins for P2P Meeting';
                  } else if (activityType.contains('referral')) {
                    message = 'Peers Global Coins for Referral Passed';
                  } else if (activityType.contains('testimonial')) {
                    message = 'Peers Global Coins for Testimonial';
                  }
                }
              }
            } catch (e) {
              // Use default message if fetch fails
            }
            
            if (context.mounted) {
              CoinNotificationDialog.show(
                context,
                coinsEarned: state.increaseAmount!,
                message: message,
              );
            }
          }
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          drawer: _buildDrawer(),
          appBar: AppBar(
                  backgroundColor: Colors.blue.shade50,
                  elevation: 0,
                  leading: Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(
                        Icons.menu,
                        color: AppColor.headingtext,
                      ),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  actions: [
                    // Coins Button
                    BlocBuilder<CoinBloc, CoinState>(
                      builder: (context, coinState) {
                        // Get coins balance from state
                        int coinsBalance = 0;
                        if (coinState is CoinLoaded) {
                          coinsBalance = coinState.coinsBalance;
                        }
                        
                        // Format number with commas
                        String formattedCoins = coinsBalance.toString();
                        if (coinsBalance >= 1000) {
                          formattedCoins = coinsBalance.toString().replaceAllMapped(
                            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                            (Match m) => '${m[1]},',
                          );
                        }
                        
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const CoinsScreen(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: Image.asset(
                                        'assets/coin.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      formattedCoins,
                                      style: const TextStyle(
                                        color: AppColor.headingtext,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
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
              if (state.posts.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () async {
                    context.read<PostFeedBloc>().add(const RefreshPostsEvent());
                  },
                  child: ListView(
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.7,
                        child: const Center(
                          child: Text(
                            'No Posts Yet.',
                            style: TextStyle(
                              fontSize: 16,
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
                  itemCount: state.posts.length + (state.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == state.posts.length) {
                      // Loading indicator for pagination
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final post = state.posts[index];
                    return PostCard(
                      post: post,
                      onLike: () => _handleLike(post),
                      onComment: () => _handleComment(post),
                      onShare: () => _handleShare(post),
                      onReport: () => _handleReport(post),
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
                              style: const TextStyle(
                                fontSize: 16,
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
      ),
      ),
    );
  }

  Widget _buildDrawer() {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;
    
    return Drawer(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
          // Drawer Header - Responsive
          Container(
            decoration: BoxDecoration(
              color: AppColor.buttonbackgroundcolor,
            ),
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              bottom: 16,
            ),
            child: _isLoadingProfile
                ? SizedBox(
                    height: isSmallScreen ? 120 : 160,
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Profile Avatar - Clickable
                          GestureDetector(
                            onTap: () {
                              if (_profile!.avatar.startsWith('http')) {
                                _showFullScreenImage(context, _profile!.avatar);
                              }
                            },
                            child: _profile!.avatar.startsWith('http')
                                ? CircleAvatar(
                                    radius: AppAvatarSizes.drawer,
                                    backgroundImage: NetworkImage(_profile!.avatar) as ImageProvider,
                                    onBackgroundImageError: (exception, stackTrace) {
                                      // Handle image loading error - fallback to default icon
                                    },
                                    child: null,
                                  )
                                : CircleAvatar(
                                    radius: AppAvatarSizes.drawer,
                                    backgroundImage: _profile!.avatar.startsWith('assets/')
                                        ? AssetImage(_profile!.avatar)
                                        : null,
                                    child: (!_profile!.avatar.startsWith('assets/'))
                                        ? Icon(
                                            Icons.person,
                                            size: AppAvatarSizes.getDiameter(AppAvatarSizes.drawer),
                                            color: Colors.white70,
                                          )
                                        : null,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          // Name and Details - Flexible
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Full Name
                                Text(
                                  _profile!.fullName.isNotEmpty ? _profile!.fullName : 'User',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmallScreen ? 18 : 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                // Show designation and company
                                if ((_profile!.designation != null && _profile!.designation!.isNotEmpty) || 
                                    (_profile!.companyName != null && _profile!.companyName!.isNotEmpty))
                                  Flexible(
                                    child: Text(
                                      [
                                        if (_profile!.designation != null && _profile!.designation!.isNotEmpty) 
                                          _profile!.designation!,
                                        if (_profile!.companyName != null && _profile!.companyName!.isNotEmpty) 
                                          'at ${_profile!.companyName!}',
                                      ].join(' '),
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: isSmallScreen ? 12 : 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  )
                                else
                                  Text(
                                    _profile!.username.isNotEmpty ? _profile!.username : '@user',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: isSmallScreen ? 12 : 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          // Menu Items - Responsive
          const Divider(height: 1, thickness: 1),
          _buildDrawerMenuItem(
            icon: Icons.description_outlined,
            title: 'Circulars',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Circulars Feature Coming Soon!')),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.feedback_outlined,
            title: 'Feedback',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Feedback Feature Coming Soon!')),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.star_outline,
            title: 'Rate App',
            onTap: () {
              Navigator.pop(context);
              _rateApp();
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.share_outlined,
            title: 'Share App',
            onTap: () {
              Navigator.pop(context);
              _shareApp();
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.contact_support_outlined,
            title: 'Contact Us',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact Us Feature Coming Soon!')),
              );
            },
          ),
          const Divider(height: 1, thickness: 1),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.transparent,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text(
                          'Logout',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColor.headingtext,
                          ),
                        ),
                        content: const Text(
                          'Are you sure you want to logout?',
                          style: TextStyle(color: Colors.black87),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context); // Close dialog
                              // Logout - clear auth state
                              context.read<AuthBloc>().add(const AuthLoggedOut());
                              // Navigate to login screen and clear navigation stack
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            child: const Text(
                              'Logout',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColor.headingtext.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.logout,
                          color: AppColor.headingtext,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Logout',
                          style: TextStyle(
                            color: AppColor.headingtext,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: Colors.grey.shade400,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),
          // Follow Us On Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
            child: Center(
              child: Text(
                'Follow Us On',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSocialLogo(
                  imagePath: 'assets/linkdin.png',
                  url: 'https://www.linkedin.com/company/peersglobal',
                ),
                const SizedBox(width: 24),
                _buildSocialLogo(
                  imagePath: 'assets/instagram.png',
                  url: 'https://www.instagram.com/peersglobal/?hl=en',
                ),
                const SizedBox(width: 24),
                _buildSocialLogo(
                  imagePath: 'assets/facebook.png',
                  url: 'https://www.facebook.com/PeersGlobalCommunity/',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
              ],
            ),
          ),
          // Website Link at bottom
          Container(
            padding: const EdgeInsets.only(bottom: 48),
            child: Center(
              child: InkWell(
                onTap: () async {
                  try {
                    const urlString = 'https://www.peersglobal.com';
                    final uri = Uri.parse(urlString);
                    
                    // Try to launch the URL with multiple fallback modes
                    try {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (launchError) {
                      try {
                        await launchUrl(uri, mode: LaunchMode.platformDefault);
                      } catch (e) {
                        try {
                          await launchUrl(uri, mode: LaunchMode.inAppWebView);
                        } catch (finalError) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not open link. Error: $finalError'),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        }
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error opening link: $e'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  }
                },
                child: Text(
                  'www.peersglobal.com',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Helper method to build responsive drawer menu items
  Widget _buildDrawerMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    FontWeight? fontWeight,
  }) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: isSmallScreen ? 14 : 16,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (iconColor ?? AppColor.headingtext).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? AppColor.headingtext,
                    size: isSmallScreen ? 20 : 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: textColor ?? AppColor.headingtext,
                      fontWeight: fontWeight ?? FontWeight.w600,
                      fontSize: isSmallScreen ? 15 : 16,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Helper method to build social media logo buttons
  Widget _buildSocialLogo({
    required String imagePath,
    required String url,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          try {
            String urlString = url.trim();
            
            // Ensure URL has a protocol
            if (!urlString.startsWith('http://') && !urlString.startsWith('https://')) {
              urlString = 'https://$urlString';
            }
            
            final uri = Uri.parse(urlString);
            
            // Validate URI
            if (!uri.hasScheme || (!uri.hasAuthority && uri.path.isEmpty)) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid URL format')),
                );
              }
              return;
            }
            
            // Try to launch the URL with multiple fallback modes
            try {
              // First try with external application mode (opens in browser)
              await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
            } catch (launchError) {
              // If external application fails, try with platform default mode
              try {
                await launchUrl(uri, mode: LaunchMode.platformDefault);
              } catch (e) {
                // If both modes fail, try inAppWebView as last resort
                try {
                  await launchUrl(uri, mode: LaunchMode.inAppWebView);
                } catch (finalError) {
                  // If all modes fail, show error
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not open link. Error: $finalError'),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                }
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error opening link: $e'),
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade200,
              width: 1,
            ),
          ),
          child: Image.asset(
            imagePath,
            width: 40,
            height: 40,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                Icons.link,
                size: 32,
                color: Colors.grey.shade600,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 80),
          children: [
            // Top circular avatars section - exactly like image
            _buildTopAvatarsShimmer(),
            const SizedBox(height: 24),
            // First content block
            _buildContentBlockShimmer(),
            const SizedBox(height: 24),
            // Second content block
            _buildContentBlockShimmer(),
          ],
        ),
        // Floating Action Button - bottom right like image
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
          // Large rounded content block - exactly like image
          ShimmerContainer(
            width: double.infinity,
            height: 220,
            borderRadius: 16,
          ),
          const SizedBox(height: 16),
          // First text line - full width
          ShimmerContainer(
            width: double.infinity,
            height: 14,
            borderRadius: 7,
          ),
          const SizedBox(height: 12),
          // Second text line - shorter like image
          ShimmerContainer(
            width: 220,
            height: 14,
            borderRadius: 7,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildShimmerAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Container(
        color: Colors.blue.shade50,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SafeArea(
          child: Row(
            children: [
              ShimmerContainer(
                width: 40,
                height: 40,
                borderRadius: 20,
              ),
              const Spacer(),
              ShimmerContainer(
                width: 100,
                height: 32,
                borderRadius: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerPostCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header shimmer - matches PostCard header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                          // Avatar shimmer
                ShimmerContainer(
                  width: 50,
                  height: 50,
                  borderRadius: 25,
                ),
                const SizedBox(width: 12),
                // Name and time shimmer
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(
                        width: 140,
                        height: 16,
                        borderRadius: 8,
                      ),
                      const SizedBox(height: 6),
                      ShimmerContainer(
                        width: 100,
                        height: 12,
                        borderRadius: 6,
                      ),
                    ],
                  ),
                ),
                // More options icon shimmer
                ShimmerContainer(
                  width: 24,
                  height: 24,
                  borderRadius: 12,
                ),
              ],
            ),
          ),
          // Content text shimmer - matches post content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerContainer(
                  width: double.infinity,
                  height: 14,
                  borderRadius: 7,
                ),
                const SizedBox(height: 8),
                ShimmerContainer(
                  width: double.infinity,
                  height: 14,
                  borderRadius: 7,
                ),
                const SizedBox(height: 8),
                ShimmerContainer(
                  width: 250,
                  height: 14,
                  borderRadius: 7,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Media shimmer - matches post image/video
          ShimmerContainer(
            width: double.infinity,
            height: 350,
            borderRadius: 0,
          ),
          const SizedBox(height: 12),
          // Action buttons shimmer - matches like, comment, share, report
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    ShimmerContainer(
                      width: 24,
                      height: 24,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 8),
                    ShimmerContainer(
                      width: 30,
                      height: 16,
                      borderRadius: 8,
                    ),
                  ],
                ),
                Row(
                  children: [
                    ShimmerContainer(
                      width: 24,
                      height: 24,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 8),
                    ShimmerContainer(
                      width: 30,
                      height: 16,
                      borderRadius: 8,
                    ),
                  ],
                ),
                ShimmerContainer(
                  width: 24,
                  height: 24,
                  borderRadius: 12,
                ),
                ShimmerContainer(
                  width: 24,
                  height: 24,
                  borderRadius: 12,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Divider
          const Divider(height: 1),
        ],
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.broken_image_rounded,
                          size: 64,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Failed to load image',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

