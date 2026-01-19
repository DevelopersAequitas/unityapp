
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
import 'package:unity/models/profile_model.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';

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
  // For advertisement PageView on home banner
  final PageController _adPageController = PageController();
  int _currentAdPage = 0;
  UserProfile? _profile;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    // Fetch coins using BLoC
    context.read<CoinBloc>().add(const FetchCoinsEvent());

    // Listen to advertisement page changes
    _adPageController.addListener(() {
      final nextPage = _adPageController.page?.round() ?? 0;
      if (nextPage != _currentAdPage && mounted) {
        setState(() {
          _currentAdPage = nextPage;
        });
      }
    });
  }

  @override
  void dispose() {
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
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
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
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Members feature coming soon!')),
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
          height: 210,
          child: PageView.builder(
            controller: _adPageController,
            itemCount: ads.length,
            itemBuilder: (context, index) => ads[index],
          ),
        ),
        const SizedBox(height: 8),
        _buildAdPageIndicator(
          itemCount: ads.length,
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
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
            // App Logo/Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.people, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    style: AppTypography.h3.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            
            // Main Text
            Text(
              line1,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              highlight,
              style: TextStyle(
                color: Colors.yellow.shade300,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            
            // Features
            _buildTripFeature(Icons.handshake_outlined, feature1),
            const SizedBox(height: 4),
            _buildTripFeature(Icons.calendar_today_outlined, feature2),
            
            const SizedBox(height: 6),
            
            // CTA Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColor.buttonbackgroundcolor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.explore, color: Colors.white, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    cta,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }

  Widget _buildAdPageIndicator({
    required int itemCount,
    required int currentIndex,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(itemCount, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isActive ? 10 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? AppColor.buttonbackgroundcolor
                : AppColor.borderLight,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildTripFeature(IconData icon, String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 12),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
              fontSize: 10,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
          const SizedBox(height: 12),
          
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Text(
              'Recommended Meet-Ups',
              style: AppTypography.h3.copyWith(
                color: AppColor.textHeading,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
          ),
          
          // Business Section
          _buildMeetUpSection(
            title: 'Business',
            isBusiness: true,
          ),
          
          const SizedBox(height: 20),
          
          // Interest Section
          _buildMeetUpSection(
            title: 'Interest',
            isBusiness: false,
          ),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMeetUpSection({
    required String title,
    required bool isBusiness,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(height: 12),
        
        // Profile Cards List
        SizedBox(
          height: 120,
          child: _buildMeetUpList(isBusiness: isBusiness),
        ),
      ],
    );
  }

  Widget _buildMeetUpList({required bool isBusiness}) {
    final List<Map<String, String>> sampleProfiles = isBusiness
        ? [
            {'firstName': 'Ixjxjj', 'lastName': 'Jxjxjj', 'avatar': ''},
            {'firstName': 'Ixjxjj', 'lastName': 'Jxjxjj', 'avatar': ''},
            {'firstName': 'Yash', 'lastName': 'Soni', 'avatar': ''},
            {'firstName': 'Amit', 'lastName': 'Parikh', 'avatar': ''},
          ]
        : [
            {'firstName': 'Anuj', 'lastName': 'Tosniwal', 'avatar': ''},
            {'firstName': 'Ritesh', 'lastName': 'Soni', 'avatar': ''},
            {'firstName': 'Kuldeep', 'lastName': 'Singh', 'avatar': ''},
            {'firstName': 'Jaimin', 'lastName': 'Thakkar', 'avatar': ''},
          ];

    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: sampleProfiles.length,
      itemBuilder: (context, index) {
        final profile = sampleProfiles[index];
        return GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('View ${profile['firstName']} ${profile['lastName']}\'s profile'),
                duration: const Duration(seconds: 1),
              ),
            );
          },
          child: Container(
            width: 90,
            margin: const EdgeInsets.only(right: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColor.buttonbackgroundcolor,
                      width: 2.5,
                    ),
                    color: Colors.white,
                  ),
                  child: profile['avatar']!.isNotEmpty
                      ? ClipOval(
                          child: Image.network(
                            profile['avatar']!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                                child: Icon(
                                  Icons.person_outline,
                                  size: 32,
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
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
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
                            size: 32,
                            color: AppColor.textSecondary,
                          ),
                        ),
                ),
                const SizedBox(height: 10),
                Column(
                  children: [
                    Text(
                      profile['firstName']!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      profile['lastName']!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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

