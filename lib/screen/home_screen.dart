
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
import 'package:unity/theme/typography/app_typography.dart';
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
import 'package:unity/screen/timeline_feed_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/events_list_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/p2p_meetings_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'dart:math';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'dart:async';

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
  static const int _adItemCount = 3;
  static const int _adLoopBase = 1000;
  DateTime? _lastBackPressTime;
  int _currentIndex = 0;
  // For advertisement PageView on home banner (infinite-like loop)
  late final PageController _adPageController;
  int _currentAdPage = 0;
  Timer? _adAutoScrollTimer;
  UserProfile? _profile;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();
  final ConnectionService _connectionService = ConnectionService();
  final ApiService _apiService = ApiService();

  // Recommended meet-ups data
  List<MemberListItem> _businessMeetUps = [];
  List<MemberListItem> _interestMeetUps = [];
  bool _isLoadingMeetUps = false;
  String? _meetUpsError;

  @override
  void initState() {
    super.initState();
    // Initialize PageController with a high initial page so user can swipe in a loop-like way
    _adPageController = PageController(
      initialPage: _adItemCount * _adLoopBase,
      viewportFraction: 1.0,
    );

    _loadProfileData();
    _loadRecommendedMeetUps();
    // Fetch coins using BLoC
    context.read<CoinBloc>().add(const FetchCoinsEvent());

    // Listen to advertisement page changes (normalize to logical index)
    _adPageController.addListener(() {
      final rawPage = _adPageController.page;
      if (rawPage == null) return;

      final logicalIndex = rawPage.round() % _adItemCount;
      if (logicalIndex != _currentAdPage && mounted) {
        setState(() {
          _currentAdPage = logicalIndex;
        });
      }
    });

    // Auto-rotate advertisement pages in an infinite loop
    _adAutoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_adPageController.hasClients) return;

      // Use controller's current page if available, otherwise fallback to loop base
      final current = _adPageController.page?.round() ??
          (_adItemCount * _adLoopBase);
      final nextPage = current + 1;

      _adPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _adAutoScrollTimer?.cancel();
    _adPageController.dispose();
    super.dispose();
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

  Future<void> _loadRecommendedMeetUps() async {
    setState(() {
      _isLoadingMeetUps = true;
      _meetUpsError = null;
    });

    try {
      // Get current user ID to exclude from recommendations
      String? currentUserId;
      try {
        final response = await _apiService.get('/auth/me', requiresAuth: true);
        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(response.body);
          final userData = data['data'] ?? data;
          currentUserId = userData['id']?.toString();
        }
      } catch (e) {
        print('Error getting current user ID: $e');
      }

      // Fetch all members and connections in parallel
      final results = await Future.wait([
        _connectionService.getAllMembers(),
        _connectionService.getMyConnections(),
      ]);

      if (!mounted) return;

      final allMembers = results[0] as List<MemberListItem>;
      final connections = results[1] as List<MemberListItem>;

      // Get connection IDs for filtering
      final connectionIds = connections.map((c) => c.id).toSet();

      // Filter out current user, existing connections, and members without profile photos
      final availableMembers = allMembers.where((member) {
        if (currentUserId != null && member.id == currentUserId) {
          return false; // Exclude current user
        }
        if (connectionIds.contains(member.id)) {
          return false; // Exclude already connected members
        }
        final photo = member.profilePhotoUrl;
        if (photo == null || photo.isEmpty || !photo.startsWith('http')) {
          return false; // Temporarily show only members with a valid profile picture
        }
        return true;
      }).toList();

      // Randomly shuffle and select members
      final random = Random();
      final shuffled = List<MemberListItem>.from(availableMembers)..shuffle(random);

      // Take up to 8 for Business, then next 8 for Interest
      final business = shuffled.take(8).toList();
      final interest = shuffled.skip(8).take(8).toList();

      setState(() {
        _businessMeetUps = business;
        // If we don't have enough for interest, reuse business list
        _interestMeetUps = interest.isNotEmpty ? interest : business;
        _isLoadingMeetUps = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMeetUps = false;
        _meetUpsError = 'Could not load recommended meet-ups';
      });
      print('Error loading recommended meet-ups: $e');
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
              style: AppTypography.labelSmall.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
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
          MaterialPageRoute(
            builder: (context) => const MyConnectionsScreen(
              showOnlyConnections: true,
              bottomNavIndex: 1, // Highlight My Peers tab
            ),
          ),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        );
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
                                      style: AppTypography.bodyLarge.copyWith(
                                        color: AppColor.headingtext,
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
          body: _buildHomeBody(),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),
      ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting Banner
          _buildGreetingBanner(),
          
          // Feature Icons Section
          _buildFeatureIcons(),
          
          // Trip Factory Advertisement
          _buildTripFactoryBanner(),
          
          // Navigation Cards
          _buildNavigationCards(),
          
          // Recommended Meet-Ups Section
          _buildRecommendedMeetUps(),
          
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildGreetingBanner() {
    final userName = _profile?.fullName ?? 
                     (_profile?.firstName != null && _profile?.lastName != null
                        ? '${_profile!.firstName} ${_profile!.lastName}'
                        : 'User');
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Text(
        'Hi $userName !',
        style: AppTypography.h2.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColor.textHeading,
          fontSize: 22,
        ),
      ),
    );
  }

  Widget _buildSubscriptionBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColor.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Renew Zoobiz subscription to access all premium features',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: AppColor.buttonbackgroundcolor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'RENEW',
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureIcons() {
    final cardWidth = (MediaQuery.of(context).size.width - 56) / 4;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildFeatureIcon(
            icon: Icons.people_outline,
            label: 'Members',
            size: cardWidth,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyConnectionsScreen(
                    initialTabIndex: 0,
                    bottomNavIndex: 0, // Keep Home tab active, don't switch to My Peers
                  ),
                ),
              );
            },
          ),
          _buildFeatureIcon(
            icon: Icons.location_on_outlined,
            label: 'Geo Tags',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Geo Tags feature coming soon!')),
              );
            },
          ),
          _buildFeatureIcon(
            icon: Icons.description_outlined,
            label: 'Seasonal Greetings',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Seasonal Greetings feature coming soon!')),
              );
            },
          ),
          _buildFeatureIcon(
            icon: Icons.credit_card_outlined,
            label: 'V Card',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('V Card feature coming soon!')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureIcon({
    required IconData icon,
    required String label,
    required double size,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColor.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColor.borderLight,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: AppColor.buttonbackgroundcolor),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w500,
                fontSize: 11,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripFactoryBanner() {
    // Swipeable advertisement cards using PageView
    final ads = [
      _buildTripFactorySlide(
        title: 'Unity Network',
        line1: 'CONNECT WITH',
        highlight: 'BUSINESS PEERS',
        feature1: 'Business Deals & Opportunities',
        feature2: 'P2P Meetings & Connections',
        cta: 'Explore Now',
      ),
      _buildTripFactorySlide(
        title: 'Grow Your Business',
        line1: 'DISCOVER',
        highlight: 'NEW OPPORTUNITIES',
        feature1: 'Quality Referrals From Peers',
        feature2: 'Events, Meets & More',
        cta: 'Get Started',
      ),
      _buildTripFactorySlide(
        title: 'Build Connections',
        line1: 'EXPAND YOUR',
        highlight: 'BUSINESS NETWORK',
        feature1: 'Members Across Communities',
        feature2: 'Instant P2P Meets',
        cta: 'Connect Now',
      ),
    ];

    return Column(
      children: [
        SizedBox(
          // Extra height to avoid any bottom overflow on small screens
          height: 250,
          child: PageView.builder(
            controller: _adPageController,
            // no itemCount → effectively infinite builder; we map index via modulo
            itemBuilder: (context, index) {
              // Advanced carousel effect: center card is bigger and more opaque
              double page = 0;
              if (_adPageController.hasClients &&
                  _adPageController.page != null) {
                page = _adPageController.page!;
              } else {
                page = _currentAdPage.toDouble();
              }

              final diff = (page - index).abs();
              final scale = (1 - diff * 0.1).clamp(0.9, 1.0);
              final opacity = (1 - diff * 0.4).clamp(0.4, 1.0);

              final logicalIndex = index % _adItemCount;

              return Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: ads[logicalIndex],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _buildAdPageIndicator(
          itemCount: _adItemCount,
          currentIndex: _currentAdPage,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildTripFactorySlide({
    required String title,
    required String line1,
    required String highlight,
    required String feature1,
    required String feature2,
    required String cta,
  }) {
    return Container(
      // Smaller horizontal margin so the banner visually appears wider
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.buttonbackgroundcolor,
            AppColor.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative background circle
          Positioned(
            right: -30,
            top: -20,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
          ),
          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // App Logo/Title + small badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.groups_2_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.h3.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Main Text
              Text(
                line1,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                highlight,
                style: TextStyle(
                  color: Colors.yellow.shade300,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),

              // Features as modern chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildTripFeature(Icons.handshake_outlined, feature1),
                  _buildTripFeature(Icons.calendar_today_outlined, feature2),
                ],
              ),

              const SizedBox(height: 8),

              // CTA Button
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.explore_rounded,
                          color: AppColor.buttonbackgroundcolor, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        cta,
                        style: TextStyle(
                          color: AppColor.buttonbackgroundcolor,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded,
                          color: AppColor.buttonbackgroundcolor, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdPageIndicator({
    required int itemCount,
    required int currentIndex,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(itemCount, (index) {
          final isActive = index == currentIndex;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: isActive ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(
                      colors: [
                        AppColor.buttonbackgroundcolor,
                        AppColor.secondary,
                      ],
                    )
                  : null,
              color: isActive ? null : AppColor.borderLight,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTripFeature(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.borderLight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.borderLight,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
              const SizedBox(height: 10),
          
          // Navigation Cards Grid - Reduced height
          SizedBox(
            height: 180,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.timeline_outlined,
                          label: 'Timeline',
                          hasNotification: true,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const TimelineFeedScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.add_circle_outline,
                          label: 'Add Requirement',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RequirementsScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.event_outlined,
                          label: 'Events',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EventsListScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EventGalleryScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard({
    required IconData icon,
    required String label,
    bool hasNotification = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColor.borderLight,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 24,
                        color: AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (hasNotification)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColor.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedMeetUps() {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isSmallScreen = width < 360;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallScreen) {
        return base * 0.85;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    // If still loading, show a soft shimmer-like placeholder
    if (_isLoadingMeetUps) {
      return Container(
        margin: EdgeInsets.symmetric(
          horizontal: scaleFor(20),
          vertical: scaleFor(12),
        ),
        decoration: BoxDecoration(
          color: AppColor.primaryUltraLight,
          borderRadius: BorderRadius.circular(scaleFor(20)),
        ),
        padding: EdgeInsets.fromLTRB(
          scaleFor(20),
          scaleFor(18),
          scaleFor(20),
          scaleFor(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: scaleFor(180),
              height: scaleFor(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                borderRadius: BorderRadius.circular(scaleFor(8)),
              ),
            ),
            SizedBox(height: scaleFor(12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(4, (index) {
                return Column(
                  children: [
                    Container(
                      width: scaleFor(60),
                      height: scaleFor(60),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                    SizedBox(height: scaleFor(6)),
                    Container(
                      width: scaleFor(50),
                      height: scaleFor(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(scaleFor(6)),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      );
    }

    // If no data, don't render the section
    if (_businessMeetUps.isEmpty && _interestMeetUps.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: scaleFor(20),
        vertical: scaleFor(12),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.primaryUltraLight,
            Colors.white,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(scaleFor(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: scaleFor(18),
            offset: Offset(0, scaleFor(8)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Padding(
            padding: EdgeInsets.fromLTRB(
              scaleFor(20),
              scaleFor(18),
              scaleFor(20),
              scaleFor(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recommended Meet-Ups',
                        style: AppTypography.h3.copyWith(
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w700,
                          fontSize: scaleFor(18),
                        ),
                      ),
                      SizedBox(height: scaleFor(4)),
                      Text(
                        'People you should connect with',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontSize: scaleFor(12),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: scaleFor(8)),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: scaleFor(10),
                      vertical: scaleFor(6),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(scaleFor(999)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: scaleFor(14),
                          color: AppColor.buttonbackgroundcolor,
                        ),
                        SizedBox(width: scaleFor(4)),
                        Flexible(
                          child: Text(
                            'Smart',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: scaleFor(11),
                              fontWeight: FontWeight.w600,
                              color: AppColor.buttonbackgroundcolor,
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
            ),
          ),
          
          // Business Section
          if (_businessMeetUps.isNotEmpty)
            _buildMeetUpSection(
              title: 'Business',
              members: _businessMeetUps,
            ),
          
          SizedBox(height: scaleFor(20)),
          
          // Interest Section
          if (_interestMeetUps.isNotEmpty)
            _buildMeetUpSection(
              title: 'Interest',
              members: _interestMeetUps,
            ),
          
          SizedBox(height: scaleFor(20)),
        ],
      ),
    );
  }

  Widget _buildMeetUpSection({
    required String title,
    required List<MemberListItem> members,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isSmallScreen = width < 360;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallScreen) {
        return base * 0.85;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title + pill
        Padding(
          padding: EdgeInsets.symmetric(horizontal: scaleFor(20)),
          child: Row(
            children: [
              Text(
                title,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                  fontSize: scaleFor(15),
                ),
              ),
              SizedBox(width: scaleFor(8)),
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: scaleFor(8),
                    vertical: scaleFor(3),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(scaleFor(999)),
                  ),
                  child: Text(
                    title == 'Business' ? 'Business Matches' : 'By Interests',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: scaleFor(10),
                      color: AppColor.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: scaleFor(12)),

        // Profile row
        _buildMeetUpList(members: members),
        SizedBox(height: scaleFor(8)),
      ],
    );
  }

  Widget _buildMeetUpList({required List<MemberListItem> members}) {
    if (members.isEmpty) {
      return const SizedBox.shrink();
    }

    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isSmallScreen = width < 360;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallScreen) {
        return base * 0.85;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    // Calculate responsive card width based on screen size
    double cardWidth = scaleFor(90);
    if (isSmallScreen) {
      cardWidth = (width - scaleFor(40)) / 4.5; // Fit more cards on small screens
    } else if (isTablet) {
      cardWidth = scaleFor(100);
    }

    return SizedBox(
      height: scaleFor(120),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: scaleFor(20)),
        itemCount: members.length,
        itemBuilder: (context, index) {
          final member = members[index];
          return Container(
            width: cardWidth,
            margin: EdgeInsets.only(right: scaleFor(12)),
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('View ${member.displayName}\'s profile'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: scaleFor(70),
                    height: scaleFor(70),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.buttonbackgroundcolor,
                        width: scaleFor(2.5),
                      ),
                      color: Colors.white,
                    ),
                    child: (member.profilePhotoUrl != null &&
                            member.profilePhotoUrl!.startsWith('http'))
                        ? ClipOval(
                            child: Image.network(
                              member.profilePhotoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: Icon(
                                    Icons.person_outline,
                                    size: scaleFor(32),
                                    color: AppColor.textSecondary,
                                  ),
                                );
                              },
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: scaleFor(20),
                                      height: scaleFor(20),
                                      child: CircularProgressIndicator(
                                        strokeWidth: scaleFor(2),
                                        value: loadingProgress.expectedTotalBytes != null
                                            ? loadingProgress.cumulativeBytesLoaded /
                                                loadingProgress.expectedTotalBytes!
                                            : null,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          AppColor.buttonbackgroundcolor,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: Icon(
                              Icons.person_outline,
                              size: scaleFor(32),
                              color: AppColor.textSecondary,
                            ),
                          ),
                  ),
                  SizedBox(height: scaleFor(10)),
                  Text(
                    member.displayName,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: scaleFor(12),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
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
                                  style: AppTypography.h3.copyWith(
                                    color: Colors.white,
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
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  )
                                else
                                  Text(
                                    _profile!.username.isNotEmpty ? _profile!.username : '@user',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.white70,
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
                        title: Text(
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
                            child: Text(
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
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColor.headingtext,
                            fontWeight: FontWeight.w600,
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
                style: AppTypography.bodySmall.copyWith(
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
                  style: AppTypography.bodySmall.copyWith(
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
                    style: AppTypography.bodyLarge.copyWith(
                      color: textColor ?? AppColor.headingtext,
                      fontWeight: fontWeight ?? FontWeight.w600,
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
                        Text(
                          'Failed to load image',
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white70,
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


