import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/timeline_feed_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';

class HomeDrawer extends StatefulWidget {
  const HomeDrawer({super.key});

  @override
  State<HomeDrawer> createState() => _HomeDrawerState();
}

class _HomeDrawerState extends State<HomeDrawer> {
  final ProfileService _profileService = ProfileService();
  final P2PMeetingService _meetingService = P2PMeetingService();
  static UserProfile? _cachedProfile;
  UserProfile? _profile;
  bool _isLoadingProfile = true;
  int _meetingRequestsCount = 0;
  Timer? _meetingCountTimer;

  @override
  void initState() {
    super.initState();
    if (_cachedProfile != null) {
      _profile = _cachedProfile;
      _isLoadingProfile = false;
    } else {
      _fetchProfile();
    }
    _loadMeetingRequestsCount();
    _startMeetingCountTimer();
  }

  @override
  void dispose() {
    _meetingCountTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchProfile() async {
    setState(() => _isLoadingProfile = true);
    final profileData = await _profileService.getProfile();
    if (mounted) {
      if (profileData['success'] == true && profileData['data'] != null) {
        setState(() {
          final rawData = profileData['data'];
          Map<String, dynamic> data = {};
          if (rawData is Map<String, dynamic>) {
            if (rawData.containsKey('data') && rawData['data'] is Map) {
              data = rawData['data'] as Map<String, dynamic>;
            } else {
              data = rawData;
            }
          }
          _profile = UserProfile(
            id: data['id']?.toString() ?? '1',
            fullName:
                data['display_name']?.toString() ??
                (data['first_name'] != null || data['last_name'] != null
                    ? '${data['first_name'] ?? ''} ${data['last_name'] ?? ''}'
                          .trim()
                    : 'User'),
            username: data['username']?.toString() ?? '@user',
            bio:
                data['short_bio']?.toString() ??
                data['bio']?.toString() ??
                data['about']?.toString() ??
                '',
            avatar: _extractProfilePhotoUrl(data),
            location: data['location']?.toString(),
            website: data['website']?.toString(),
            posts: data['posts'] is int
                ? data['posts']
                : (int.tryParse(data['posts']?.toString() ?? '0') ?? 0),
            connections: data['connections'] is int
                ? data['connections']
                : (int.tryParse(data['connections']?.toString() ?? '0') ?? 0),
            badges: data['badges'] is int
                ? data['badges']
                : (int.tryParse(data['badges']?.toString() ?? '0') ?? 0),
            designation: data['designation']?.toString(),
            companyName: data['company_name']?.toString(),
            medalRank:
                data['medal_rank']?.toString() ??
                data['rank']?.toString() ??
                data['medalRank']?.toString(),
            isOwnProfile: true,
          );
          _cachedProfile = _profile;
        });
      }
      setState(() => _isLoadingProfile = false);
    }
  }

  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      final url = profilePhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }
    final url =
        profileData['profile_photo_url']?.toString() ??
        profileData['avatar_url']?.toString() ??
        profileData['avatar']?.toString();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return url;
    }
    return 'assets/peersuser.png';
  }

  // void _showFullScreenImage(BuildContext context, String imageUrl) {
  //   Navigator.of(context).push(
  //     MaterialPageRoute(
  //       builder: (context) => Scaffold(
  //         backgroundColor: Colors.black,
  //         appBar: AppBar(
  //           backgroundColor: Colors.black,
  //           iconTheme: const IconThemeData(color: Colors.white),
  //           elevation: 0,
  //         ),
  //         body: Center(
  //           child: InteractiveViewer(
  //             minScale: 0.5,
  //             maxScale: 4.0,
  //             child: Image.network(
  //               imageUrl,
  //               fit: BoxFit.contain,
  //               loadingBuilder: (_, child, prog) => prog == null
  //                   ? child
  //                   : const Center(
  //                       child: CircularProgressIndicator(
  //                         valueColor: AlwaysStoppedAnimation(Colors.white),
  //                       ),
  //                     ),
  //               errorBuilder: (_, __, ___) => Center(
  //                 child: Column(
  //                   mainAxisAlignment: MainAxisAlignment.center,
  //                   children: [
  //                     const Icon(
  //                       Icons.broken_image_rounded,
  //                       size: 64,
  //                       color: Colors.white70,
  //                     ),
  //                     const SizedBox(height: 16),
  //                     Text(
  //                       'Failed',
  //                       style: AppTypography.bodyLarge.copyWith(
  //                         color: Colors.white70,
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Future<void> _loadMeetingRequestsCount() async {
    try {
      final count = await _meetingService.getPendingMeetingCount();
      if (mounted) {
        setState(() {
          _meetingRequestsCount = count;
        });
      }
    } catch (_) {
      // Silently ignore - badge will show 0
    }
  }

  void _startMeetingCountTimer() {
    _meetingCountTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _loadMeetingRequestsCount();
    });
  }

  Future<void> _rateApp() async {
    try {
      String url;
      if (Platform.isAndroid) {
        url =
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        url = 'https://apps.apple.com/app/id1234567890';
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rating not available on this platform'),
            ),
          );
        }
        return;
      }
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _shareApp() async {
    try {
      const baseMessage =
          '''Hey,\nHow are you doing?\nI am Entrepreneur at Peers Global, a trusted entrepreneur community focused on growth, collaboration, and long-term relationships.\n\nI felt this platform could add value to your journey, so sharing this with you.\nJust explore and see if it resonates.''';
      String shareText = '$baseMessage\n\n';
      if (Platform.isAndroid) {
        shareText +=
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        shareText += 'https://apps.apple.com/app/id1234567890';
      }
      await Share.share(shareText);
    } catch (_) {}
  }

  Widget _buildDrawerMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    int? badgeCount,
  }) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: isSmallScreen ? 8 : 10,
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: (iconColor ?? AppColor.headingtext).withValues(
                          alpha: 0.1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: iconColor ?? AppColor.headingtext,
                        size: isSmallScreen ? 16 : 20,
                      ),
                    ),
                    // Badge for notification count
                    if (badgeCount != null && badgeCount > 0)
                      Positioned(
                        right: -10,
                        top: -10,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : badgeCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: textColor ?? AppColor.headingtext,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Icon(
                  Iconsax.arrow_right_3,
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

  Widget _buildSocialLogo({
    required String imagePath,
    required String url,
    bool isSmallScreen = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          try {
            String urlString = url.trim();
            if (!urlString.startsWith('http')) urlString = 'https://$urlString';
            final uri = Uri.parse(urlString);
            if (!uri.hasScheme) return;
            try {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            } catch (_) {
              try {
                await launchUrl(uri, mode: LaunchMode.inAppWebView);
              } catch (_) {}
            }
          } catch (_) {}
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200, width: 1),
          ),
          child: Image.asset(
            imagePath,
            width: isSmallScreen ? 28 : 36,
            height: isSmallScreen ? 28 : 36,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Iconsax.link,
              size: isSmallScreen ? 24 : 32,
              color: Colors.grey.shade600,
            ),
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
                loadingBuilder: (_, child, prog) => prog == null
                    ? child
                    : const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                errorBuilder: (_, __, ___) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Iconsax.image,
                        size: 64,
                        color: Colors.white70,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Failed',
                        style: AppTypography.bodyLarge.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenHeight < 700;
    final drawerWidth = screenWidth > 350 ? 240.0 : screenWidth * 0.65;

    return Drawer(
      width: drawerWidth,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColor.buttonbackgroundcolor,
                  ),
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 12,
                    right: 12,
                    bottom: 12,
                  ),
                  child: _isLoadingProfile
                      ? SizedBox(
                          height: isSmallScreen ? 120 : 160,
                          child: const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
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
                                      _showFullScreenImage(
                                        context,
                                        _profile!.avatar,
                                      );
                                    }
                                  },
                                  child: AnimatedRankAvatar(
                                    avatarUrl: _profile!.avatar,
                                    userName: _profile!.fullName,
                                    showRank:
                                        false, // Badge removed as requested
                                    size: AppAvatarSizes.getDiameter(
                                      AppAvatarSizes.large,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Name and Details - Flexible
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Full Name
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _profile!.fullName.isNotEmpty
                                                  ? _profile!.fullName
                                                  : 'User',
                                              style: AppTypography.bodyLarge
                                                  .copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      if ((_profile!.designation != null &&
                                              _profile!
                                                  .designation!
                                                  .isNotEmpty) ||
                                          (_profile!.companyName != null &&
                                              _profile!
                                                  .companyName!
                                                  .isNotEmpty))
                                        Flexible(
                                          child: Text(
                                            [
                                              if (_profile!.designation !=
                                                      null &&
                                                  _profile!
                                                      .designation!
                                                      .isNotEmpty)
                                                _profile!.designation!,
                                              if (_profile!.companyName !=
                                                      null &&
                                                  _profile!
                                                      .companyName!
                                                      .isNotEmpty)
                                                (_profile!.designation !=
                                                            null &&
                                                        _profile!
                                                            .designation!
                                                            .isNotEmpty)
                                                    ? 'at ${_profile!.companyName!}'
                                                    : _profile!.companyName!,
                                            ].join(' '),
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color: Colors.white70,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        )
                                      else
                                        Text(
                                          _profile!.username.isNotEmpty
                                              ? _profile!.username
                                              : '@user',
                                          style: AppTypography.bodySmall
                                              .copyWith(color: Colors.white70),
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
                const Divider(height: 1, thickness: 1),
                _buildDrawerMenuItem(
                  icon: Iconsax.document_text,
                  title: 'Circulars',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CircularsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.gallery,
                  title: 'Gallery',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EventGalleryScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.play_circle,
                  title: 'Videos',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TimelineFeedScreen(
                          showOnlyVideos: true,
                          title: 'Videos',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.ranking,
                  title: 'Leaderboard',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LeaderboardScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.calendar_1,
                  title: 'Meeting Schedule',
                  badgeCount: _meetingRequestsCount,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MeetingScheduleScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.receipt_2,
                  title: 'Invoices',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const InvoiceListScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.star1,
                  title: 'Rate App',
                  onTap: () {
                    Navigator.pop(context);
                    _rateApp();
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.share,
                  title: 'Share App',
                  onTap: () {
                    Navigator.pop(context);
                    _shareApp();
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.setting_2,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SettingsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerMenuItem(
                  icon: Iconsax.message_question,
                  title: 'Submit Feedback',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AskFormScreen(),
                      ),
                    ).then((_) {
                      if (mounted) {
                        try {
                          context.read<CoinBloc>().add(
                            const RefreshCoinsEvent(),
                          );
                        } catch (_) {}
                      }
                    });
                  },
                ),
                const Divider(height: 1, thickness: 1),
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BlockedUsersScreen(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColor.headingtext.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Iconsax.close_circle,
                                color: AppColor.headingtext,
                                size: isSmallScreen ? 16 : 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Blocked Users',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.headingtext,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            Icon(
                              Iconsax.arrow_right_3,
                              color: Colors.grey.shade400,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        // Capture root context before popping
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        Navigator.pop(context);
                        _cachedProfile = null;
                        DialogUtils.showLogoutDialog(rootContext);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColor.headingtext.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Iconsax.logout,
                                color: AppColor.headingtext,
                                size: isSmallScreen ? 16 : 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Logout',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.headingtext,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            Icon(
                              Iconsax.arrow_right_3,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildSocialLogo(
                          imagePath: 'assets/linkdin.png',
                          url: 'https://www.linkedin.com/company/peersglobal',
                          isSmallScreen: isSmallScreen,
                        ),
                        const SizedBox(width: 16),
                        _buildSocialLogo(
                          imagePath: 'assets/instagram.png',
                          url: 'https://www.instagram.com/peersglobal/?hl=en',
                          isSmallScreen: isSmallScreen,
                        ),
                        const SizedBox(width: 16),
                        _buildSocialLogo(
                          imagePath: 'assets/facebook.png',
                          url: 'https://www.facebook.com/PeersGlobalCommunity/',
                          isSmallScreen: isSmallScreen,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(bottom: 48),
            child: Center(
              child: InkWell(
                onTap: () async {
                  try {
                    final uri = Uri.parse('https://www.peersglobal.com');
                    try {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (_) {
                      try {
                        await launchUrl(uri, mode: LaunchMode.platformDefault);
                      } catch (_) {}
                    }
                  } catch (_) {}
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
}
