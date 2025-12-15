import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/screen/feed_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadProfileData();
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
          } else {
            // If API call fails, use default profile
            setState(() {
              _profile = UserProfile(
                id: '1',
                fullName: 'User',
                username: '@user',
                bio: '',
                avatar: 'assets/unity.png',
                location: null,
                website: null,
                posts: 0,
                connections: 0,
                badges: 0,
                isOwnProfile: widget.isOwnProfile,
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
              avatar: 'assets/unity.png',
              location: null,
              website: null,
              posts: 0,
              connections: 0,
              badges: 0,
              isOwnProfile: widget.isOwnProfile,
            );
            _isLoadingProfile = false;
          });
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
          avatar: 'assets/unity.png',
          location: null,
          website: null,
          posts: 0,
          connections: 0,
          badges: 0,
          isOwnProfile: widget.isOwnProfile,
        );
        _isLoadingProfile = false;
      });
    }

    _loadBadgesAndSocialLinks();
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
    return 'assets/unity.png';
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
          MaterialPageRoute(builder: (context) => const FeedScreen()),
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
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 4:
        // Already on profile
        break;
    }
  }

  Future<bool> _onWillPop() async {
    // Navigate to HomeScreen (index 0) and show warning
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
    
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please press back again to exit'),
          duration: Duration(seconds: 2),
          backgroundColor: AppColor.buttonbackgroundcolor,
        ),
      );
      return false;
    }
    return true;
  }

  void _handleLogout() {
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
                  (route) => false, // Remove all previous routes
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
    final double horizontalPadding = scaleFor(16);
    final double verticalPadding = scaleFor(16);
    final double avatarRadius = scaleFor(50);
    final double nameFontSize = scaleFor(24);
    final double usernameFontSize = scaleFor(16);
    final double bioFontSize = scaleFor(14);
    final double buttonFontSize = scaleFor(16);
    final double buttonVerticalPadding = scaleFor(14);
    final double tabBarHeight = scaleFor(48);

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
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _profile?.isOwnProfile == true
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
        title: _profile?.isOwnProfile == true
            ? Row(
                children: [
                  Text(
                    'My Profile',
                    style: TextStyle(
                      color: AppColor.buttonbackgroundcolor,
                      fontWeight: FontWeight.w600,
                      fontSize: scaleFor(16),
                    ),
                  ),
                  SizedBox(width: scaleFor(16)),
                  Text(
                    'ttin',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                      fontSize: scaleFor(16),
                    ),
                  ),
                ],
              )
            : Text(
                _profile?.fullName ?? 'Profile',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                  fontSize: scaleFor(18),
                ),
              ),
        actions: [
          if (_profile?.isOwnProfile == true)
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
            )
          else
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
              tabBarHeight,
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
              : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                children: [
                  // Profile Picture and Info
                  CircleAvatar(
                    radius: avatarRadius,
                    backgroundImage: _profile!.avatar.startsWith('http') 
                        ? NetworkImage(_profile!.avatar) as ImageProvider
                        : null,
                    child: _profile!.avatar.startsWith('http')
                        ? null
                        : (_profile!.avatar == 'assets/unity.png'
                            ? Image.asset(
                                _profile!.avatar,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.person,
                                    size: avatarRadius,
                                    color: Colors.grey.shade400,
                                  );
                                },
                              )
                            : Icon(
                                Icons.person,
                                size: avatarRadius,
                                color: Colors.grey.shade400,
                              )),
                    onBackgroundImageError: _profile!.avatar.startsWith('http')
                        ? (exception, stackTrace) {
                            // Handle image loading error - will show default icon
                          }
                        : null,
                  ),
                  SizedBox(height: scaleFor(12)),
                  // Display Name (from API: display_name)
                  Text(
                    _profile!.fullName.isNotEmpty ? _profile!.fullName : 'User',
                    style: TextStyle(
                      fontSize: nameFontSize,
                      fontWeight: FontWeight.bold,
                      color: AppColor.headingtext,
                    ),
                  ),
                  SizedBox(height: scaleFor(8)),
                  // Designation and Company Name (from API: designation, company_name)
                  if ((_profile!.designation != null && _profile!.designation!.isNotEmpty) || 
                      (_profile!.companyName != null && _profile!.companyName!.isNotEmpty))
                    Text(
                      [
                        if (_profile!.designation != null && _profile!.designation!.isNotEmpty) 
                          _profile!.designation!,
                        if (_profile!.companyName != null && _profile!.companyName!.isNotEmpty) 
                          'at ${_profile!.companyName!}',
                      ].join(' '),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: usernameFontSize,
                        color: AppColor.buttonbackgroundcolor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  if ((_profile!.designation == null || _profile!.designation!.isEmpty) && 
                      (_profile!.companyName == null || _profile!.companyName!.isEmpty))
                    Text(
                      _profile!.username.isNotEmpty ? _profile!.username : '@user',
                      style: TextStyle(
                        fontSize: usernameFontSize,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  SizedBox(height: scaleFor(12)),
                  // Short Bio (from API: short_bio)
                  if (_profile!.bio.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: scaleFor(8)),
                      child: Text(
                        _profile!.bio,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: bioFontSize,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  SizedBox(height: scaleFor(16)),

                  // Professional Information Section
                  if (_profile!.experienceYears != null || 
                      _profile!.experienceSummary != null ||
                      _profile!.skills.isNotEmpty ||
                      _profile!.interests.isNotEmpty ||
                      _profile!.socialLinks != null) ...[
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(scaleFor(16)),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Professional Information',
                            style: TextStyle(
                              fontSize: scaleFor(18),
                              fontWeight: FontWeight.bold,
                              color: AppColor.headingtext,
                            ),
                          ),
                          SizedBox(height: scaleFor(16)),
                          
                          // Experience
                          if (_profile!.experienceYears != null || _profile!.experienceSummary != null) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.work_outline,
                                  size: scaleFor(20),
                                  color: AppColor.buttonbackgroundcolor,
                                ),
                                SizedBox(width: scaleFor(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (_profile!.experienceYears != null)
                                        Text(
                                          '${_profile!.experienceYears} Years of Experience',
                                          style: TextStyle(
                                            fontSize: scaleFor(14),
                                            fontWeight: FontWeight.w600,
                                            color: AppColor.headingtext,
                                          ),
                                        ),
                                      if (_profile!.experienceSummary != null) ...[
                                        SizedBox(height: scaleFor(4)),
                                        Text(
                                          _profile!.experienceSummary!,
                                          style: TextStyle(
                                            fontSize: scaleFor(13),
                                            color: Colors.grey.shade700,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: scaleFor(16)),
                          ],

                          // Skills
                          if (_profile!.skills.isNotEmpty) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.stars_outlined,
                                  size: scaleFor(20),
                                  color: AppColor.buttonbackgroundcolor,
                                ),
                                SizedBox(width: scaleFor(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Skills',
                                        style: TextStyle(
                                          fontSize: scaleFor(14),
                                          fontWeight: FontWeight.w600,
                                          color: AppColor.headingtext,
                                        ),
                                      ),
                                      SizedBox(height: scaleFor(8)),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: _profile!.skills.map((skill) {
                                          return Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: scaleFor(12),
                                              vertical: scaleFor(6),
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              skill,
                                              style: TextStyle(
                                                fontSize: scaleFor(12),
                                                color: AppColor.buttonbackgroundcolor,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: scaleFor(16)),
                          ],

                          // Interests
                          if (_profile!.interests.isNotEmpty) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.favorite_outline,
                                  size: scaleFor(20),
                                  color: AppColor.buttonbackgroundcolor,
                                ),
                                SizedBox(width: scaleFor(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Interests',
                                        style: TextStyle(
                                          fontSize: scaleFor(14),
                                          fontWeight: FontWeight.w600,
                                          color: AppColor.headingtext,
                                        ),
                                      ),
                                      SizedBox(height: scaleFor(8)),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: _profile!.interests.map((interest) {
                                          return Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: scaleFor(12),
                                              vertical: scaleFor(6),
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              interest,
                                              style: TextStyle(
                                                fontSize: scaleFor(12),
                                                color: AppColor.buttonbackgroundcolor,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: scaleFor(16)),
                          ],

                          // Social Links
                          if (_profile!.socialLinks != null &&
                              (_profile!.socialLinks!.linkedin != null ||
                               _profile!.socialLinks!.facebook != null ||
                               _profile!.socialLinks!.instagram != null ||
                               _profile!.socialLinks!.website != null)) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.link,
                                  size: scaleFor(20),
                                  color: AppColor.buttonbackgroundcolor,
                                ),
                                SizedBox(width: scaleFor(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Social Links',
                                        style: TextStyle(
                                          fontSize: scaleFor(14),
                                          fontWeight: FontWeight.w600,
                                          color: AppColor.headingtext,
                                        ),
                                      ),
                                      SizedBox(height: scaleFor(8)),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 8,
                                        children: [
                                          if (_profile!.socialLinks!.linkedin != null)
                                            _buildSocialLinkChip('LinkedIn', Icons.business, _profile!.socialLinks!.linkedin!),
                                          if (_profile!.socialLinks!.facebook != null)
                                            _buildSocialLinkChip('Facebook', Icons.facebook, _profile!.socialLinks!.facebook!),
                                          if (_profile!.socialLinks!.instagram != null)
                                            _buildSocialLinkChip('Instagram', Icons.camera_alt, _profile!.socialLinks!.instagram!),
                                          if (_profile!.socialLinks!.website != null)
                                            _buildSocialLinkChip('Website', Icons.language, _profile!.socialLinks!.website!),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: scaleFor(16)),
                  ],

                  // Action Buttons
                  if (_profile!.isOwnProfile)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: EdgeInsets.symmetric(
                            vertical: buttonVerticalPadding,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditProfileScreen(profile: _profile!),
                            ),
                          );
                          if (result == true) {
                            // Refresh profile data after successful update
                            _loadProfileData();
                          }
                        },
                        child: Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: buttonFontSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                vertical: buttonVerticalPadding,
                              ),
                              side: BorderSide(color: AppColor.buttonbackgroundcolor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {},
                            child: Text(
                              'Connect',
                              style: TextStyle(
                                color: AppColor.buttonbackgroundcolor,
                                fontSize: buttonFontSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: scaleFor(12)),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                              padding: EdgeInsets.symmetric(
                                vertical: buttonVerticalPadding,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {},
                            child: Text(
                              'Message',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: buttonFontSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                  SizedBox(height: scaleFor(24)),

                  // Statistics
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatCard(
                        _profile!.posts.toString(),
                        'Posts',
                        scaleFor,
                      ),
                      _buildStatCard(
                        _profile!.connections.toString(),
                        'Connections',
                        scaleFor,
                      ),
                      if (_profile!.isOwnProfile)
                        _buildStatCard(
                          _profile!.badges.toString(),
                          'Badges',
                          scaleFor,
                        )
                      else
                        _buildStatCard(
                          '12',
                          'Mutuals',
                          scaleFor,
                        ),
                    ],
                  ),

                  // Quick Actions (for own profile) - Only Badges and Social Links
                  if (_profile!.isOwnProfile) ...[
                    SizedBox(height: scaleFor(24)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildQuickActionButton(
                          'Badges',
                          Icons.emoji_events,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BadgesScreen(badges: _badges),
                              ),
                            );
                          },
                          scaleFor,
                        ),
                        _buildQuickActionButton(
                          'Social Links',
                          Icons.link,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SocialLinksScreen(
                                  socialLinks: _socialLinks,
                                ),
                              ),
                            );
                          },
                          scaleFor,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Tabs
            SizedBox(
              height: tabBarHeight,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColor.buttonbackgroundcolor,
                unselectedLabelColor: Colors.grey.shade600,
                indicatorColor: AppColor.buttonbackgroundcolor,
                labelStyle: TextStyle(
                  fontSize: scaleFor(13),
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: scaleFor(13),
                  fontWeight: FontWeight.w500,
                ),
                tabs: const [
                  Tab(text: 'My Posts'),
                  Tab(text: 'Saved'),
                  Tab(text: 'Mentions'),
                ],
              ),
            ),

            // Tab Content
            SizedBox(
              height: height * (isLargeTablet ? 0.55 : isTablet ? 0.5 : 0.45),
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPostsGrid(isTablet: isTablet, isLargeTablet: isLargeTablet, scaleFor: scaleFor),
                  _buildSavedGrid(isTablet: isTablet, isLargeTablet: isLargeTablet, scaleFor: scaleFor),
                  _buildMentionsList(scaleFor: scaleFor),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(20), vertical: scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: scaleFor(20),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: scaleFor(4)),
          Text(
            label,
            style: TextStyle(
              fontSize: scaleFor(12),
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(
    String label,
    IconData icon,
    VoidCallback onTap,
    double Function(double) scaleFor,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(12)),
        decoration: BoxDecoration(
          color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColor.buttonbackgroundcolor, size: scaleFor(24)),
            SizedBox(height: scaleFor(4)),
            Text(
              label,
              style: TextStyle(
                fontSize: scaleFor(12),
                color: AppColor.buttonbackgroundcolor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostsGrid({
    required bool isTablet,
    required bool isLargeTablet,
    required double Function(double) scaleFor,
  }) {
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 2;
    return GridView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(8),
        mainAxisSpacing: scaleFor(8),
        childAspectRatio: 1,
      ),
      itemCount: 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/unity.png',
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSavedGrid({
    required bool isTablet,
    required bool isLargeTablet,
    required double Function(double) scaleFor,
  }) {
    final int crossAxisCount = isLargeTablet ? 4 : isTablet ? 3 : 2;
    return GridView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(8),
        mainAxisSpacing: scaleFor(8),
        childAspectRatio: 1,
      ),
      itemCount: 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/unity.png',
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMentionsList({required double Function(double) scaleFor}) {
    return ListView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      itemCount: 5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Card(
          margin: EdgeInsets.only(bottom: scaleFor(12)),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: AssetImage('assets/unity.png'),
            ),
            title: const Text('User mentioned you'),
            subtitle: Text('${index + 1} hours ago'),
          ),
        );
      },
    );
  }

  Widget _buildSocialLinkChip(String label, IconData icon, String url) {
    return InkWell(
      onTap: () {
        // TODO: Open URL in browser
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColor.buttonbackgroundcolor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColor.headingtext,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileShimmer(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    double avatarRadius,
    double tabBarHeight,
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
          // Complete Profile Banner Shimmer - Each component
          Padding(
            padding: EdgeInsets.all(horizontalPadding),
            child: Container(
              padding: EdgeInsets.all(scaleFor(16)),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(scaleFor(12)),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  // Icon shimmer
                  ShimmerContainer(
                    width: scaleFor(24),
                    height: scaleFor(24),
                    borderRadius: scaleFor(12),
                  ),
                  SizedBox(width: scaleFor(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title shimmer
                        ShimmerContainer(
                          width: scaleFor(150),
                          height: scaleFor(16),
                          borderRadius: scaleFor(8),
                        ),
                        SizedBox(height: scaleFor(4)),
                        // Subtitle shimmer
                        ShimmerContainer(
                          width: scaleFor(100),
                          height: scaleFor(12),
                          borderRadius: scaleFor(6),
                        ),
                      ],
                    ),
                  ),
                  // Button shimmer
                  ShimmerContainer(
                    width: scaleFor(80),
                    height: scaleFor(36),
                    borderRadius: scaleFor(8),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: scaleFor(16)),
          
          // Profile Header Shimmer - Each component individually
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: Column(
              children: [
                // Profile Picture Shimmer
                ShimmerContainer(
                  width: avatarRadius * 2,
                  height: avatarRadius * 2,
                  borderRadius: avatarRadius,
                ),
                SizedBox(height: scaleFor(12)),
                // Name Shimmer
                ShimmerContainer(
                  width: scaleFor(200),
                  height: nameFontSize,
                  borderRadius: scaleFor(12),
                ),
                SizedBox(height: scaleFor(8)),
                // Designation Shimmer
                ShimmerContainer(
                  width: scaleFor(180),
                  height: usernameFontSize,
                  borderRadius: scaleFor(8),
                ),
                SizedBox(height: scaleFor(12)),
                // Bio Shimmer - Multiple lines
                ShimmerContainer(
                  width: double.infinity,
                  height: bioFontSize,
                  borderRadius: scaleFor(7),
                ),
                SizedBox(height: scaleFor(8)),
                ShimmerContainer(
                  width: scaleFor(280),
                  height: bioFontSize,
                  borderRadius: scaleFor(7),
                ),
                SizedBox(height: scaleFor(16)),
                
                // Professional Information Section Shimmer - Each element
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(scaleFor(16)),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(scaleFor(12)),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section title
                      ShimmerContainer(
                        width: scaleFor(180),
                        height: scaleFor(18),
                        borderRadius: scaleFor(9),
                      ),
                      SizedBox(height: scaleFor(16)),
                      // Experience row
                      Row(
                        children: [
                          ShimmerContainer(
                            width: scaleFor(20),
                            height: scaleFor(20),
                            borderRadius: scaleFor(10),
                          ),
                          SizedBox(width: scaleFor(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerContainer(
                                  width: scaleFor(160),
                                  height: scaleFor(14),
                                  borderRadius: scaleFor(7),
                                ),
                                SizedBox(height: scaleFor(4)),
                                ShimmerContainer(
                                  width: scaleFor(220),
                                  height: scaleFor(12),
                                  borderRadius: scaleFor(6),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: scaleFor(16)),
                      // Skills row
                      Row(
                        children: [
                          ShimmerContainer(
                            width: scaleFor(20),
                            height: scaleFor(20),
                            borderRadius: scaleFor(10),
                          ),
                          SizedBox(width: scaleFor(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerContainer(
                                  width: scaleFor(60),
                                  height: scaleFor(14),
                                  borderRadius: scaleFor(7),
                                ),
                                SizedBox(height: scaleFor(8)),
                                Wrap(
                                  spacing: scaleFor(8),
                                  runSpacing: scaleFor(8),
                                  children: List.generate(3, (index) {
                                    return ShimmerContainer(
                                      width: scaleFor(70),
                                      height: scaleFor(28),
                                      borderRadius: scaleFor(14),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: scaleFor(16)),
                
                // Edit Profile Button Shimmer
                ShimmerContainer(
                  width: double.infinity,
                  height: buttonVerticalPadding * 2 + buttonFontSize,
                  borderRadius: scaleFor(12),
                ),
                SizedBox(height: scaleFor(24)),
                
                // Statistics Shimmer - Each stat card individually
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCardShimmer(scaleFor),
                    _buildStatCardShimmer(scaleFor),
                    _buildStatCardShimmer(scaleFor),
                  ],
                ),
                SizedBox(height: scaleFor(24)),
                
                // Quick Actions Shimmer - Each action button individually
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildQuickActionShimmer(scaleFor),
                    _buildQuickActionShimmer(scaleFor),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Bar Shimmer - Each tab individually
          Container(
            height: tabBarHeight,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildTabShimmer(scaleFor),
                _buildTabShimmer(scaleFor),
                _buildTabShimmer(scaleFor),
              ],
            ),
          ),
          
          // Tab Content Shimmer - Each grid item individually
          SizedBox(
            height: height * (isLargeTablet ? 0.55 : isTablet ? 0.5 : 0.45),
            child: GridView.builder(
              padding: EdgeInsets.all(scaleFor(16)),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isLargeTablet ? 4 : isTablet ? 3 : 2,
                crossAxisSpacing: scaleFor(8),
                mainAxisSpacing: scaleFor(8),
                childAspectRatio: 1,
              ),
              itemCount: 6,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                return ShimmerContainer(
                  width: double.infinity,
                  height: double.infinity,
                  borderRadius: scaleFor(8),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCardShimmer(double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(20), vertical: scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // Number shimmer
          ShimmerContainer(
            width: scaleFor(40),
            height: scaleFor(20),
            borderRadius: scaleFor(10),
          ),
          SizedBox(height: scaleFor(4)),
          // Label shimmer
          ShimmerContainer(
            width: scaleFor(60),
            height: scaleFor(12),
            borderRadius: scaleFor(6),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionShimmer(double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(12)),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(scaleFor(12)),
      ),
      child: Column(
        children: [
          // Icon shimmer
          ShimmerContainer(
            width: scaleFor(32),
            height: scaleFor(32),
            borderRadius: scaleFor(16),
          ),
          SizedBox(height: scaleFor(4)),
          // Label shimmer
          ShimmerContainer(
            width: scaleFor(80),
            height: scaleFor(12),
            borderRadius: scaleFor(6),
          ),
        ],
      ),
    );
  }

  Widget _buildTabShimmer(double Function(double) scaleFor) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Tab text shimmer
        ShimmerContainer(
          width: scaleFor(70),
          height: scaleFor(16),
          borderRadius: scaleFor(8),
        ),
        SizedBox(height: scaleFor(4)),
        // Tab indicator shimmer
        ShimmerContainer(
          width: scaleFor(40),
          height: scaleFor(3),
          borderRadius: scaleFor(1.5),
        ),
      ],
    );
  }
}
