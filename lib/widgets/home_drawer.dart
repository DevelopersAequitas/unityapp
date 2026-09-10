import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/event_videos_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/utils/dialog_utils.dart';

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
            businessSubCategory: data['business_sub_category']?.toString(),
            medalRank:
                data['medal_rank']?.toString() ??
                data['rank']?.toString() ??
                data['medalRank']?.toString(),
            referralCode: data['referral_code']?.toString(),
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
    return '';
  }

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
        url = AppEnvironment.playStoreUrl;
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
      final communityName = AppEnvironment.product == Product.fampreneur
          ? 'Fempreneur'
          : (AppEnvironment.product == Product.greenpreneur ? 'Greenpreneur' : 'Peers Global');
      final baseMessage =
          'Hey,\nHow are you doing?\nI am Entrepreneur at $communityName, a trusted entrepreneur community focused on growth, collaboration, and long-term relationships.\n\nI felt this platform could add value to your journey, so sharing this with you.\nJust explore and see if it resonates.';
      String shareText = '$baseMessage\n\n';
      if (Platform.isAndroid) {
        shareText += AppEnvironment.playStoreUrl;
      } else if (Platform.isIOS) {
        shareText += 'https://apps.apple.com/app/id1234567890';
      }
      await SharePlus.instance.share(ShareParams(text: shareText));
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
    required dynamic icon,
    required String url,
    required String type, // 'instagram', 'facebook', 'linkedin'
    bool isSmallScreen = false,
  }) {
    final double iconSize = isSmallScreen ? 28 : 36;

    Widget iconWidget;
    if (type == 'instagram') {
      iconWidget = ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF405DE6),
            Color(0xFF5851DB),
            Color(0xFF833AB4),
            Color(0xFFC13584),
            Color(0xFFE1306C),
            Color(0xFFFD1D1D),
            Color(0xFFF56040),
            Color(0xFFFCAF45),
            Color(0xFFFFDC80),
          ],
        ).createShader(bounds),
        child: FaIcon(icon, color: Colors.white, size: iconSize),
      );
    } else {
      final Color iconColor = type == 'facebook'
          ? const Color(0xFF1877F2)
          : const Color(0xFF0A66C2);
      iconWidget = FaIcon(icon, color: iconColor, size: iconSize);
    }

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
          child: iconWidget,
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
          body: SizedBox.expand(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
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
                  errorBuilder: (_, _, _) => Center(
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenHeight < 700;
    final drawerWidth = screenWidth > 350 ? 240.0 : screenWidth * 0.65;

    final defaultDrawerItems = [
      {
        'key': 'circulars',
        'label': 'Circulars',
        'icon': Iconsax.document_text,
        'feature_key': 'circulars',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CircularsScreen(),
            ),
          );
        }
      },
      {
        'key': 'gallery',
        'label': 'Gallery',
        'icon': Iconsax.gallery,
        'feature_key': 'gallery',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const EventGalleryScreen(),
            ),
          );
        }
      },
      {
        'key': 'videos',
        'label': 'Videos',
        'icon': Iconsax.play_circle,
        'feature_key': 'videos',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const EventVideosScreen(),
            ),
          );
        }
      },
      {
        'key': 'meeting_schedule',
        'label': 'Meeting Schedule',
        'icon': Iconsax.calendar_1,
        'feature_key': 'meeting_schedule',
        'badgeCount': _meetingRequestsCount,
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const MeetingScheduleScreen(),
            ),
          );
        }
      },
      {
        'key': 'invoices',
        'label': 'Invoices',
        'icon': Iconsax.receipt_2,
        'feature_key': 'invoices',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const InvoiceListScreen(),
            ),
          );
        }
      },
      {
        'key': 'blocked_users',
        'label': 'Blocked Users',
        'icon': Iconsax.user_minus,
        'feature_key': 'blocked_users',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const BlockedUsersView(),
            ),
          );
        }
      },
      {
        'key': 'welcome_creative',
        'label': 'Welcome Creative',
        'icon': Iconsax.magicpen,
        'feature_key': 'welcome_creative',
        'onTap': () {
          Navigator.pop(context);
          if (_profile == null) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WelcomeCreativeTemplateScreen(
                membershipTier: _profile!.medalRank ?? 'Unity Peer',
                memberName: _profile!.fullName,
                avatarUrl: _profile!.avatar,
                designation: _profile!.designation,
                companyName: _profile!.companyName,
                companyCategory: _profile!.businessSubCategory,
              ),
            ),
          );
        }
      },
      {
        'key': 'rate_app',
        'label': 'Rate App',
        'icon': Iconsax.star,
        'feature_key': '',
        'onTap': () {
          Navigator.pop(context);
          _rateApp();
        }
      },
      {
        'key': 'share_app',
        'label': 'Share App',
        'icon': Iconsax.share,
        'feature_key': '',
        'onTap': () {
          Navigator.pop(context);
          _shareApp();
        }
      },
      {
        'key': 'settings',
        'label': 'Settings',
        'icon': Iconsax.setting_2,
        'feature_key': '',
        'onTap': () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SettingsScreen(),
            ),
          );
        }
      },
      {
        'key': 'feedback',
        'label': 'Submit Feedback',
        'icon': Iconsax.message_question,
        'feature_key': 'feedback',
        'onTap': () async {
          Navigator.pop(context);
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const FeedbackScreen(),
            ),
          );
          if (!context.mounted) return;
          try {
            context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
          } catch (_) {}
        }
      },
      {
        'key': 'logout',
        'label': 'Logout',
        'icon': Iconsax.logout,
        'feature_key': '',
        'onTap': () {
          final rootContext = Navigator.of(context, rootNavigator: true).context;
          Navigator.pop(context);
          _cachedProfile = null;
          DialogUtils.showLogoutDialog(rootContext);
        }
      }
    ];

    return ListenableBuilder(
      listenable: AppConfigService.instance,
      builder: (context, _) {
        final List<Map<String, dynamic>> rawDrawerMenu = AppConfigService.instance.getNavigationMenu('drawer');
        final List<Map<String, dynamic>> finalItems = [];

        if (rawDrawerMenu.isNotEmpty) {
          final sortedRaw = List<Map<String, dynamic>>.from(rawDrawerMenu);
          sortedRaw.sort((a, b) => (a['sort_order'] ?? a['order'] ?? 0).compareTo(b['sort_order'] ?? b['order'] ?? 0));

          for (final rawItem in sortedRaw) {
            final key = rawItem['menu_key'] ?? rawItem['item_key'] ?? rawItem['key'] ?? '';
            
            final dynamic isEnabledRaw = rawItem['is_enabled'] ?? rawItem['is_active'];
            bool isEnabled = true;
            if (isEnabledRaw is bool) {
              isEnabled = isEnabledRaw;
            } else if (isEnabledRaw is String) {
              isEnabled = isEnabledRaw.toLowerCase() == 'true' || isEnabledRaw == '1';
            } else if (isEnabledRaw is num) {
              isEnabled = isEnabledRaw == 1;
            }
            if (!isEnabled) continue;

            final matchIndex = defaultDrawerItems.indexWhere((element) => element['key'] == key);
            if (matchIndex != -1) {
              final item = Map<String, dynamic>.from(defaultDrawerItems[matchIndex]);
              final fKey = item['feature_key']?.toString() ?? rawItem['feature_key']?.toString() ?? '';
              if (fKey.isNotEmpty && !AppConfigService.instance.isFeatureEnabled(fKey)) {
                continue;
              }
              final defaultTitle = rawItem['icon_name']?.toString() ?? rawItem['display_label']?.toString() ?? rawItem['label']?.toString() ?? item['label']?.toString() ?? key;
              item['label'] = AppConfigService.instance.translate(key, defaultTitle);
              finalItems.add(item);
            }
          }
        } else {
          for (final item in defaultDrawerItems) {
            final fKey = item['feature_key'] as String;
            if (fKey.isEmpty || AppConfigService.instance.isFeatureEnabled(fKey)) {
              final key = item['key'] as String;
              final updatedItem = Map<String, dynamic>.from(item);
              updatedItem['label'] = AppConfigService.instance.translate(key, item['label'] as String);
              finalItems.add(updatedItem);
            }
          }
        }

        return Drawer(
          backgroundColor: AppColor.background,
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
                                  child: UserStatusAvatar(
                                    userId: _profile!.id,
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
                ...finalItems.map((item) => _buildDrawerMenuItem(
                  icon: item['icon'] as IconData,
                  title: AppConfigService.instance.translate(item['key'] as String, item['label'] as String),
                  badgeCount: item['badgeCount'] as int?,
                  onTap: item['onTap'] as VoidCallback,
                )),
                const Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 16,
                  endIndent: 16,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
                  child: Center(
                    child: Text(
                      AppConfigService.instance.translate('follow_us', 'Follow Us On'),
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
                          icon: FontAwesomeIcons.linkedin,
                          type: 'linkedin',
                          url: AppConfigService.instance.getSocialLink('linkedin', AppEnvironment.product == Product.fampreneur ? 'https://linkedin.com/company/fempreneur' : 'https://www.linkedin.com/company/peersglobal'),
                          isSmallScreen: isSmallScreen,
                        ),
                        const SizedBox(width: 16),
                        _buildSocialLogo(
                          icon: FontAwesomeIcons.instagram,
                          type: 'instagram',
                          url: AppConfigService.instance.getSocialLink('instagram', AppEnvironment.product == Product.fampreneur ? 'https://instagram.com/fempreneur' : 'https://www.instagram.com/peersglobal/?hl=en'),
                          isSmallScreen: isSmallScreen,
                        ),
                        const SizedBox(width: 16),
                        _buildSocialLogo(
                          icon: FontAwesomeIcons.facebook,
                          type: 'facebook',
                          url: AppConfigService.instance.getSocialLink('facebook', AppEnvironment.product == Product.fampreneur ? 'https://facebook.com/fempreneur' : 'https://www.facebook.com/PeersGlobalCommunity/'),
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
                    final websiteUrl = AppConfigService.instance.getSocialLink('website', AppConfigService.instance.getAppInfo('website_url') ?? (AppEnvironment.product == Product.fampreneur ? 'https://fempreneur.club' : 'www.peersglobal.com'));
                    String urlString = websiteUrl.trim();
                    if (!urlString.startsWith('http')) urlString = 'https://$urlString';
                    final uri = Uri.parse(urlString);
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
                  AppConfigService.instance.getSocialLink('website', AppConfigService.instance.getAppInfo('website_url') ?? (AppEnvironment.product == Product.fampreneur ? 'https://fempreneur.club' : 'www.peersglobal.com')),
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
      },
    );
  }
}
