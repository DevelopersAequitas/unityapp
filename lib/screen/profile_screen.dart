import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/edit_profile_screen.dart';
import 'package:unity/screen/social_links_screen.dart';
import 'package:unity/screen/badges_screen.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/screen/post_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwnProfile;
  final UserProfile? userProfile;

  const ProfileScreen({
    super.key,
    this.isOwnProfile = true,
    this.userProfile,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 4;
  DateTime? _lastBackPressTime;
  late TabController _tabController;
  UserProfile? _profile;
  late List<BadgeModel> _badges;
  late List<SocialLink> _socialLinks;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();
  final PostService _postService = PostService();
  final ConnectionService _connectionService = ConnectionService();
  List<PostModel> _posts = [];
  bool _isLoadingPosts = false;
  List<PostModel> _savedPosts = [];
  bool _isLoadingSavedPosts = false;
  int _totalConnections = 0;
  bool _isLoadingConnections = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadProfileData();
  }

  Future<void> _loadUserPosts() async {
    if (_profile == null) return;
    
    setState(() {
      _isLoadingPosts = true;
    });

    try {
      // Use fetchCurrentUserPosts for own profile, fetchUserPosts for other users
      final result = widget.isOwnProfile
          ? await _postService.fetchCurrentUserPosts()
          : await _postService.fetchUserPosts(_profile!.id);
      
      if (mounted) {
        if (result['success'] == true) {
          final items = result['data']?['items'] as List<dynamic>? ?? [];
          setState(() {
            // Filter to only show image posts
            _posts = items
                .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
                .where((post) => post.type == PostType.image && post.imageUrl != null)
                .toList();
            _isLoadingPosts = false;
          });
        } else {
          setState(() {
            _posts = [];
            _isLoadingPosts = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _posts = [];
          _isLoadingPosts = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    // If userProfile is provided, use it (for viewing other users' profiles)
    if (widget.userProfile != null) {
      setState(() {
        _profile = widget.userProfile;
        _isLoadingProfile = false;
      });
      _loadBadgesAndSocialLinks();
      _loadUserPosts();
      return;
    }

    // For own profile, fetch from API
    if (widget.isOwnProfile) {
      setState(() {
        _isLoadingProfile = true;
      });

      try {
        final result = await _profileService.getProfile();
        
        if (mounted) {
          if (result['success'] == true) {
            final data = result['data'];
            
            // Extract profile data from API response
            // Handle nested data structure (data.data or direct data)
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
                         '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'.trim() ??
                         'User',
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
                isOwnProfile: widget.isOwnProfile,
                firstName: profileData['first_name']?.toString(),
                lastName: profileData['last_name']?.toString(),
                companyName: profileData['company_name']?.toString(),
                designation: profileData['designation']?.toString(),
              );
              _isLoadingProfile = false;
            });
            _loadUserPosts();
            // Load actual connection count for own profile
            if (widget.isOwnProfile) {
              _loadConnectionsCount();
            }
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
                isOwnProfile: widget.isOwnProfile,
              );
              _isLoadingProfile = false;
            });
            _loadUserPosts();
            // Load actual connection count for own profile
            if (widget.isOwnProfile) {
              _loadConnectionsCount();
            }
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
              isOwnProfile: widget.isOwnProfile,
            );
            _isLoadingProfile = false;
          });
          _loadUserPosts();
          // Load actual connection count for own profile
          if (widget.isOwnProfile) {
            _loadConnectionsCount();
          }
        }
      }
    } else {
      // Default profile for non-own profiles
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
          isOwnProfile: widget.isOwnProfile,
        );
        _isLoadingProfile = false;
      });
      _loadUserPosts();
    }

    _loadBadgesAndSocialLinks();
  }

  Future<void> _loadConnectionsCount() async {
    if (!widget.isOwnProfile) return;
    
    setState(() {
      _isLoadingConnections = true;
    });

    try {
      final connections = await _connectionService.getMyConnections();
      if (mounted) {
        setState(() {
          _totalConnections = connections.length;
          _isLoadingConnections = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _totalConnections = 0;
          _isLoadingConnections = false;
        });
      }
    }
  }

  /// Extract profile photo URL from API response
  /// The API may return the URL in different structures:
  /// - profile_photo.url (nested object with url field)
  /// - profile_photo_url (direct URL field)
  /// - avatar_url (alternative field name)
  /// - avatar (direct avatar field)
  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    // Try to get URL from nested profile_photo object (most common structure)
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

    // If we have profile_photo_id but no URL, we can't construct it reliably
    // The API should return the full URL. Return default for now.
    // Default fallback
    return 'assets/peersuser.png';
  }

  void _loadBadgesAndSocialLinks() {

    // Load badges
    _badges = [
      BadgeModel(
        id: '1',
        title: 'Community Helper',
        description: 'Assisted 5 new members',
        icon: 'people',
        color: AppColor.buttonbackgroundcolor,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 30)),
      ),
      BadgeModel(
        id: '2',
        title: 'Welcome Committee',
        description: 'Welcomed 3 new users',
        icon: 'wave',
        color: Colors.blue,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BadgeModel(
        id: '3',
        title: 'First Post',
        description: 'Made your first post',
        icon: 'pencil',
        color: Colors.green,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 100)),
      ),
      BadgeModel(
        id: '4',
        title: 'Super Sharer',
        description: 'Shared 10 articles',
        icon: 'share',
        color: Colors.orange,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 15)),
      ),
      BadgeModel(
        id: '5',
        title: 'Trailblazer',
        description: 'Started a new group',
        icon: 'flame',
        color: Colors.red,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 10)),
      ),
      BadgeModel(
        id: '6',
        title: 'Commentator',
        description: 'Posted 20 comments',
        icon: 'comment',
        color: Colors.blue,
        isUnlocked: true,
        unlockedDate: DateTime.now().subtract(const Duration(days: 5)),
      ),
      BadgeModel(
        id: '7',
        title: 'Early Bird',
        description: 'Login 7 days in a row',
        icon: 'calendar',
        color: Colors.grey,
        isUnlocked: false,
      ),
      BadgeModel(
        id: '8',
        title: 'Top Contributor',
        description: 'Receive 50 upvotes',
        icon: 'star',
        color: Colors.grey,
        isUnlocked: false,
      ),
    ];

    // Load social links
    _socialLinks = [
      SocialLink(
        id: '1',
        platform: 'Instagram',
        username: '@username',
        icon: 'instagram',
      ),
      SocialLink(
        id: '2',
        platform: 'Twitter',
        username: '@username',
        icon: 'twitter',
      ),
      SocialLink(
        id: '3',
        platform: 'LinkedIn',
        username: '/in/profilename',
        icon: 'linkedin',
      ),
    ];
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
        // Already on profile
        break;
    }
  }

  Future<bool> _onWillPop() async {
    // If viewing someone else's profile, behave like a normal back (pop).
    if (!widget.isOwnProfile) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      return false;
    }

    // From the "Profile" tab (own profile with bottom navigation),
    // always go back to the Home screen instead of exiting the app.
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }

    // We handled navigation manually, so don't pop this route.
    return false;
  }

  void _handleLogout() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColor.errorLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    color: AppColor.error,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                // Title
                Text(
                  'Logout',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColor.textHeading,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Content
                Text(
                  'Are you sure you want to logout?',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColor.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: AppColor.borderMedium, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close dialog
                          // Logout - clear auth state
                          context.read<AuthBloc>().add(const AuthLoggedOut());
                          // Navigate to login screen and clear navigation stack
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                            (route) => false, // Remove all previous routes
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.error,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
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

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final height = size.height;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    // Responsive scaling
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double horizontalPadding = scaleFor(20);
    final double verticalPadding = scaleFor(20);
    final double avatarRadius = scaleFor(50);
    final double nameFontSize = scaleFor(24);
    final double usernameFontSize = scaleFor(16);
    final double bioFontSize = scaleFor(14);
    final double buttonFontSize = scaleFor(16);
    final double buttonVerticalPadding = scaleFor(14);

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // Delegate back-button handling to _onWillPop,
          // which will either pop or navigate to Home.
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (widget.isOwnProfile) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: widget.isOwnProfile
            ? null
            : Text(
                _profile?.fullName ?? 'Profile',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                  fontSize: scaleFor(18),
                ),
              ),
        actions: [
          if (widget.isOwnProfile) ...[
            // Edit icon before menu (Instagram style)
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: Colors.black,
                size: scaleFor(24),
              ),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditProfileScreen(profile: _profile!),
                  ),
                );
                if (result == true) {
                  _loadProfileData();
                }
              },
            ),
            // Menu icon (3 dots)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.black),
              onSelected: (value) {
                if (value == 'logout') {
                  _handleLogout();
                }
              },
              itemBuilder: (BuildContext context) => [
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red, size: 20),
                      SizedBox(width: 12),
                      Text(
                        'Logout',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.black),
              onPressed: () {},
            ),
        ],
      ),
      body: _isLoadingProfile
          ? _buildProfileShimmer(
              scaleFor,
              horizontalPadding,
              verticalPadding,
              avatarRadius,
              height,
              isTablet,
              isLargeTablet,
              nameFontSize,
              usernameFontSize,
              bioFontSize,
              buttonFontSize,
              buttonVerticalPadding,
            )
          : _profile == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: scaleFor(48),
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(height: scaleFor(16)),
                      Text(
                        'Failed to load profile',
                        style: TextStyle(
                          fontSize: scaleFor(16),
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: scaleFor(16)),
                      ElevatedButton(
                        onPressed: () {
                          _loadProfileData();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
          children: [
            // Profile Header Section - Left Aligned
            Container(
              color: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: scaleFor(12),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Picture and Info Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Profile Picture on Left - Round Shape
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 2,
                            ),
                          ),
                          padding: EdgeInsets.all(scaleFor(2)),
                          child: _profile!.avatar.startsWith('http')
                              ? CircleAvatar(
                                  radius: scaleFor(40),
                                  backgroundImage: NetworkImage(_profile!.avatar) as ImageProvider,
                                  onBackgroundImageError: (exception, stackTrace) {},
                                )
                              : CircleAvatar(
                                  radius: scaleFor(40),
                                  backgroundColor: Colors.grey.shade200,
                                  backgroundImage: _profile!.avatar.startsWith('assets/')
                                      ? AssetImage(_profile!.avatar)
                                      : const AssetImage('assets/peersuser.png'),
                                ),
                        ),
                        
                        SizedBox(width: scaleFor(16)),
                        
                        // Name and Info on Right - Left Aligned
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Name
                              Text(
                                _profile!.fullName.isNotEmpty ? _profile!.fullName : 'User',
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                  fontSize: scaleFor(18),
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              
                              // Title/Role or Username
                              if ((_profile!.designation != null && _profile!.designation!.isNotEmpty) || 
                                  (_profile!.companyName != null && _profile!.companyName!.isNotEmpty))
                                Text(
                                  [
                                    if (_profile!.designation != null && _profile!.designation!.isNotEmpty) 
                                      _profile!.designation!,
                                    if (_profile!.companyName != null && _profile!.companyName!.isNotEmpty) 
                                      'at ${_profile!.companyName!}',
                                  ].join(' '),
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontSize: scaleFor(14),
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w400,
                                  ),
                                )
                              else if (_profile!.username.isNotEmpty)
                                Text(
                                  _profile!.username,
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontSize: scaleFor(14),
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              
                              SizedBox(height: scaleFor(8)),
                              
                              // Statistics Row - Left Aligned
                              Row(
                                children: [
                                  _buildStat(
                                    _posts.length.toString(),
                                    'Posts',
                                    scaleFor,
                                  ),
                                  SizedBox(width: scaleFor(16)),
                                  GestureDetector(
                                    onTap: () {
                                      if (widget.isOwnProfile) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const MyConnectionsScreen(initialTabIndex: 3),
                                          ),
                                        ).then((_) {
                                          // Reload connection count when returning from connections screen
                                          _loadConnectionsCount();
                                        });
                                      }
                                    },
                                    child: _buildStat(
                                      widget.isOwnProfile
                                          ? (_isLoadingConnections ? '...' : _totalConnections.toString())
                                          : _profile!.connections.toString(),
                                      'Connections',
                                      scaleFor,
                                    ),
                                  ),
                                  SizedBox(width: scaleFor(16)),
                                  _buildStat(
                                    _profile!.badges.toString(),
                                    'Badges',
                                    scaleFor,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    // Bio - Starts from left edge of screen
                    if (_profile!.bio.isNotEmpty) ...[
                      SizedBox(height: scaleFor(8)),
                      Text(
                        _profile!.bio,
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontSize: scaleFor(14),
                          color: Colors.black87,
                          height: 1.4,
                        ),
                      ),
                    ],
                    
                    SizedBox(height: scaleFor(8)),
                    
                    // Tab Bar
                    TabBar(
                      controller: _tabController,
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey.shade600,
                      indicatorColor: Colors.black,
                      indicatorWeight: 2,
                      labelStyle: TextStyle(
                        fontSize: scaleFor(14),
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: TextStyle(
                        fontSize: scaleFor(14),
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: const [
                        Tab(
                          icon: Icon(Icons.grid_view_outlined, size: 20),
                          text: 'Posts',
                        ),
                        Tab(
                          icon: Icon(Icons.bookmark_outline, size: 20),
                          text: 'Saved',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tab Content - Use Expanded to fill remaining space
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _buildPostsTab(scaleFor: scaleFor, isTablet: isTablet, isLargeTablet: isLargeTablet, height: height, horizontalPadding: horizontalPadding),
                  _buildSavedTab(scaleFor: scaleFor, isTablet: isTablet, isLargeTablet: isLargeTablet, height: height, horizontalPadding: horizontalPadding),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),
      ),
    );
  }

  Widget _buildInstagramStat(String value, String label, double Function(double) scaleFor) {
    return GestureDetector(
      onTap: () {
        // Can add navigation to detailed stats
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: scaleFor(18),
              fontWeight: FontWeight.w700,
              color: Colors.black,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(height: scaleFor(4)),
          Text(
            label,
            style: TextStyle(
              fontSize: scaleFor(13),
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDarkHeaderStat(String value, String label, double Function(double) scaleFor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: scaleFor(16),
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        SizedBox(height: scaleFor(4)),
        Text(
          label,
          style: TextStyle(
            fontSize: scaleFor(12),
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildStat(String value, String label, double Function(double) scaleFor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: scaleFor(16),
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
        SizedBox(height: scaleFor(2)),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: scaleFor(12),
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }




  Widget _buildPostsTab({
    required double Function(double) scaleFor,
    required bool isTablet,
    required bool isLargeTablet,
    required double height,
    required double horizontalPadding,
  }) {
    if (_isLoadingPosts) {
      return _buildPostsGridShimmer(scaleFor, isTablet, isLargeTablet);
    }

    if (_posts.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.grid_off_outlined,
              size: scaleFor(64),
              color: Colors.grey.shade400,
            ),
            SizedBox(height: scaleFor(16)),
            Text(
              'No Posts Yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: scaleFor(16),
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              'When You Share Photos And Videos, They\'ll Appear Here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: scaleFor(14),
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    // Instagram-style grid: 3 columns, no spacing
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 3;
    
    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
        childAspectRatio: 1,
      ),
      itemCount: _posts.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final post = _posts[index];
        return _buildPostGridItem(post, scaleFor);
      },
    );
  }

  Widget _buildPostGridItem(PostModel post, double Function(double) scaleFor) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PostDetailScreen(post: post),
            ),
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Post Image/Video
            if (post.imageUrl != null)
              post.imageUrl!.startsWith('http')
                  ? Image.network(
                      post.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey.shade200,
                          child: Icon(
                            Icons.broken_image,
                            color: Colors.grey.shade400,
                            size: scaleFor(40),
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: Colors.grey.shade200,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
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
                      post.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey.shade200,
                          child: Icon(
                            Icons.broken_image,
                            color: Colors.grey.shade400,
                            size: scaleFor(40),
                          ),
                        );
                      },
                    )
            else if (post.videoUrl != null)
              Container(
                color: Colors.black,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    post.videoUrl!.startsWith('http')
                        ? Image.network(
                            post.videoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(color: Colors.black);
                            },
                          )
                        : Image.asset(
                            post.videoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(color: Colors.black);
                            },
                          ),
                    Icon(
                      Icons.play_circle_filled,
                      color: Colors.white.withOpacity(0.8),
                      size: scaleFor(40),
                    ),
                  ],
                ),
              )
            else
              Container(
                color: Colors.grey.shade200,
                child: Icon(
                  Icons.image_outlined,
                  color: Colors.grey.shade400,
                  size: scaleFor(40),
                ),
              ),
            
            // Overlay for multiple images indicator (if needed)
            // You can add this later if posts have multiple images
          ],
        ),
      ),
    );
  }

  Widget _buildSavedTab({
    required double Function(double) scaleFor,
    required bool isTablet,
    required bool isLargeTablet,
    required double height,
    required double horizontalPadding,
  }) {
    if (_isLoadingSavedPosts) {
      return _buildPostsGridShimmer(scaleFor, isTablet, isLargeTablet);
    }

    if (_savedPosts.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.bookmark_border,
              size: scaleFor(64),
              color: Colors.grey.shade400,
            ),
            SizedBox(height: scaleFor(16)),
            Text(
              'No Saved Posts',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: scaleFor(16),
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              'Posts you save will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: scaleFor(14),
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    // Instagram-style grid: 3 columns, no spacing
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 3;
    
    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
        childAspectRatio: 1,
      ),
      itemCount: _savedPosts.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final post = _savedPosts[index];
        return _buildPostGridItem(post, scaleFor);
      },
    );
  }

  Widget _buildPostsGridShimmer(
    double Function(double) scaleFor,
    bool isTablet,
    bool isLargeTablet,
  ) {
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 3;
    
    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
        childAspectRatio: 1,
      ),
      itemCount: 9,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return ShimmerContainer(
          width: double.infinity,
          height: double.infinity,
          borderRadius: 0,
        );
      },
    );
  }


  Widget _buildArticlesTab({
    required double Function(double) scaleFor,
    required bool isTablet,
    required bool isLargeTablet,
    required double height,
  }) {
    return ListView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      itemCount: 5,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: scaleFor(16)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(12)),
            border: Border.all(
              color: Colors.grey.shade200,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: scaleFor(150),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(scaleFor(12)),
                    topRight: Radius.circular(scaleFor(12)),
                  ),
                ),
                child: Image.asset(
                  'assets/unity.png',
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
              Padding(
                padding: EdgeInsets.all(scaleFor(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Article Title ${index + 1}',
                      style: TextStyle(
                        fontSize: scaleFor(16),
                        fontWeight: FontWeight.w700,
                        color: AppColor.headingtext,
                      ),
                    ),
                    SizedBox(height: scaleFor(8)),
                    Text(
                      'Article description and summary text goes here...',
                      style: TextStyle(
                        fontSize: scaleFor(14),
                        color: AppColor.textSecondary,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCredentialListItem(String title, String description, String imagePath, String badge, double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.all(scaleFor(12)),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(scaleFor(10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail Image
          Container(
            width: scaleFor(80),
            height: scaleFor(80),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(scaleFor(8)),
              color: Colors.grey.shade200,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(scaleFor(8)),
              child: Image.asset(
                imagePath,
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: scaleFor(12)),
          // Title and Description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: scaleFor(15),
                    fontWeight: FontWeight.w700,
                    color: AppColor.headingtext,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: scaleFor(4)),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: scaleFor(12),
                    color: AppColor.textSecondary,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: scaleFor(8)),
          // Badge
          Container(
            width: scaleFor(32),
            height: scaleFor(32),
            decoration: BoxDecoration(
              color: AppColor.buttonbackgroundcolor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: scaleFor(14),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsGrid({
    required bool isTablet,
    required bool isLargeTablet,
    required double Function(double) scaleFor,
  }) {
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 3;
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
        childAspectRatio: 1,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {},
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                border: Border.all(
                  color: Colors.grey.shade300,
                  width: 0.5,
                ),
              ),
              child: Image.asset(
                'assets/unity.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildSocialLinkChip(String label, IconData icon, String url, double Function(double) scaleFor) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // TODO: Open URL in browser
        },
        borderRadius: BorderRadius.circular(scaleFor(8)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(12),
            vertical: scaleFor(8),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(8)),
            border: Border.all(
              color: AppColor.borderLight,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColor.shadowLight,
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: scaleFor(16),
                color: AppColor.buttonbackgroundcolor,
              ),
              SizedBox(width: scaleFor(6)),
              Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(12),
                  color: AppColor.headingtext,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileShimmer(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    double avatarRadius,
    double height,
    bool isTablet,
    bool isLargeTablet,
    double nameFontSize,
    double usernameFontSize,
    double bioFontSize,
    double buttonFontSize,
    double buttonVerticalPadding,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Header Shimmer - Left Aligned
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Picture + Stats Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Picture Shimmer with border effect
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey.shade200,
                      ),
                      padding: EdgeInsets.all(scaleFor(3)),
                      child: ShimmerContainer(
                        width: scaleFor(84),
                        height: scaleFor(84),
                        borderRadius: scaleFor(42),
                      ),
                    ),
                    SizedBox(width: scaleFor(16)),
                    // Name and Stats Shimmer - Left Aligned
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name Shimmer
                          ShimmerContainer(
                            width: scaleFor(180),
                            height: scaleFor(18),
                            borderRadius: scaleFor(8),
                          ),
                          SizedBox(height: scaleFor(6)),
                          // Username/Designation Shimmer
                          ShimmerContainer(
                            width: scaleFor(140),
                            height: scaleFor(14),
                            borderRadius: scaleFor(6),
                          ),
                          SizedBox(height: scaleFor(8)),
                          // Stats Shimmer
                          Row(
                            children: List.generate(3, (index) {
                              return Padding(
                                padding: EdgeInsets.only(right: scaleFor(16)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ShimmerContainer(
                                      width: scaleFor(35),
                                      height: scaleFor(16),
                                      borderRadius: scaleFor(8),
                                    ),
                                    SizedBox(height: scaleFor(4)),
                                    ShimmerContainer(
                                      width: scaleFor(50),
                                      height: scaleFor(12),
                                      borderRadius: scaleFor(6),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: scaleFor(12)),
                // Bio Shimmer
                ShimmerContainer(
                  width: double.infinity,
                  height: scaleFor(14),
                  borderRadius: scaleFor(7),
                ),
                SizedBox(height: scaleFor(6)),
                ShimmerContainer(
                  width: scaleFor(250),
                  height: scaleFor(14),
                  borderRadius: scaleFor(7),
                ),
                SizedBox(height: scaleFor(12)),
                // Tab Bar Shimmer
                Row(
                  children: [
                    ShimmerContainer(
                      width: scaleFor(70),
                      height: scaleFor(20),
                      borderRadius: scaleFor(4),
                    ),
                    SizedBox(width: scaleFor(16)),
                    ShimmerContainer(
                      width: scaleFor(70),
                      height: scaleFor(20),
                      borderRadius: scaleFor(4),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Posts Grid Shimmer (Instagram style - 3 columns, no spacing)
          SizedBox(
            height: height * (isLargeTablet ? 0.6 : isTablet ? 0.55 : 0.5),
            child: GridView.builder(
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isLargeTablet ? 4 : isTablet ? 3 : 3,
                crossAxisSpacing: scaleFor(2),
                mainAxisSpacing: scaleFor(2),
                childAspectRatio: 1,
              ),
              itemCount: 9,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                return ShimmerContainer(
                  width: double.infinity,
                  height: double.infinity,
                  borderRadius: 0,
                );
              },
            ),
          ),
        ],
      ),
    );
  }


}

// Geometric Pattern Painter for header background
class GeometricPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    // Draw geometric shapes (polygons/buildings pattern)
    final path = Path();
    
    // Draw some geometric shapes to create a pattern
    for (double x = 0; x < size.width; x += 60) {
      for (double y = 0; y < size.height; y += 60) {
        // Draw rectangles/polygons
        path.reset();
        path.moveTo(x, y);
        path.lineTo(x + 20, y - 10);
        path.lineTo(x + 40, y);
        path.lineTo(x + 40, y + 30);
        path.lineTo(x, y + 30);
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

