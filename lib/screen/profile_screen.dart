import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/screen/edit_profile_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/screen/post_detail_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/services/video_cache_service.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/screen/invoice_list_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwnProfile;
  final UserProfile? userProfile;

  const ProfileScreen({super.key, this.isOwnProfile = true, this.userProfile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  static const double _kProfileAppBarToolbarHeight = 36.0;

  /// Refreshes membership from server on this interval (own profile only).
  static const Duration _membershipPollInterval = Duration(seconds: 30);

  int _currentIndex = 0;
  DateTime? _lastBackPressTime;
  UserProfile? _profile;
  Timer? _membershipRefreshTimer;
  late List<BadgeModel> _badges;
  late List<SocialLink> _socialLinks;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();
  final PostService _postService = PostService();
  final ConnectionService _connectionService = ConnectionService();
  final ApiService _apiService = ApiService();
  List<PostModel> _posts = [];
  bool _isLoadingPosts = false;
  int _totalConnections = 0;
  bool _isLoadingConnections = false;
  String? _myReferralCode;
  String? _myReferralLink;
  bool _isLoadingReferral = false;
  bool _isGeneratingCode = false;

  /// Cover image URL from API (full image shown with [BoxFit.contain] — no cropping).
  String? _coverPhotoUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProfileData();
    if (widget.isOwnProfile) {
      _loadReferralCode();
    }
  }

  @override
  void dispose() {
    _membershipRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed &&
        mounted &&
        widget.isOwnProfile &&
        _profile != null &&
        !_isLoadingProfile) {
      unawaited(_refreshMembershipFromServer());
    }
  }

  /// Normalizes API / cache strings so only true [AccessControlService.freePeerStatus] counts.
  bool _isFreePeerTier(String? raw) {
    if (raw == null) return false;
    final n = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return n == AccessControlService.freePeerStatus;
  }

  Map<String, dynamic> _extractProfilePayload(dynamic data) {
    if (data is! Map) return <String, dynamic>{};
    final m = Map<String, dynamic>.from(data as Map);
    final inner = m['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    return m;
  }

  /// Merges top-level JSON keys with nested profile so membership dates are found
  /// whether the API puts them on the root object or under `data`.
  Map<String, dynamic> _mergeProfilePayloadForDateLookup(dynamic rawData) {
    final extracted = _extractProfilePayload(rawData);
    if (rawData is! Map) return extracted;
    final outer = Map<String, dynamic>.from(rawData as Map);
    final merged = Map<String, dynamic>.from(extracted);
    outer.forEach((k, v) {
      if (!merged.containsKey(k)) merged[k] = v;
    });
    return merged;
  }

  void _ensureMembershipPolling() {
    if (!widget.isOwnProfile || _membershipRefreshTimer != null) return;
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted && _profile != null && !_isLoadingProfile) {
        unawaited(_refreshMembershipFromServer());
      }
    });
    _membershipRefreshTimer = Timer.periodic(_membershipPollInterval, (_) {
      if (mounted && _profile != null && !_isLoadingProfile) {
        unawaited(_refreshMembershipFromServer());
      }
    });
  }

  Future<void> _onGrowPressed() async {
    await showSubscriptionBottomSheet(context);
    if (mounted && widget.isOwnProfile) {
      await _refreshMembershipFromServer();
    }
  }

  /// For viewed member profiles, fetch richer membership dates from `/members/:id`.
  Future<void> _refreshViewedMemberMembership() async {
    if (widget.isOwnProfile || !mounted || _profile == null) return;
    try {
      final detail = await _connectionService.getMemberDetail(_profile!.id);
      if (!mounted) return;

      setState(() {
        _profile = _profile?.copyWith(
          membershipStatus: detail.membershipStatus,
          membershipStartsAt:
              detail.membershipStartsAt ?? detail.circleJoinedAt,
          membershipEndsAt: detail.membershipEndsAt ?? detail.circleExpiresAt,
        );
      });
    } catch (_) {
      // Keep current member membership values.
    }
  }

  /// Sync `/auth/me` + `/profile` membership fields; safe to call often.
  Future<void> _refreshMembershipFromServer() async {
    if (!widget.isOwnProfile || !mounted) return;
    try {
      await AccessControlService.refreshFromServerIfPossible();
      if (!mounted) return;

      final result = await _profileService.getProfile();
      if (!mounted || result['success'] != true) return;

      final profileData = _extractProfilePayload(result['data']);
      final forDates = _mergeProfilePayloadForDateLookup(result['data']);
      await AccessControlService.initFromProfile(profileData);
      if (!mounted) return;

      setState(() {
        _profile = _profile?.copyWith(
          membershipStatus: profileData['membership_status']?.toString(),
          membershipStartsAt: profileData['membership_starts_at'] != null
              ? DateTime.tryParse(
                  profileData['membership_starts_at'].toString(),
                )
              : membershipDateFromProfileMap(forDates, isEnd: false),
          membershipEndsAt: profileData['membership_ends_at'] != null
              ? DateTime.tryParse(profileData['membership_ends_at'].toString())
              : membershipDateFromProfileMap(forDates, isEnd: true),
        );
      });
    } catch (_) {
      // Keep showing last known membership.
    }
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
          final loadedPosts = items
              .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
              .where(
                (post) =>
                    post.type == PostType.image || post.type == PostType.video,
              )
              .toList();

          setState(() {
            _posts = loadedPosts;
            _isLoadingPosts = false;
          });
          unawaited(_prefetchVisibleVideoPosts(loadedPosts));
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

  Future<void> _prefetchVisibleVideoPosts(List<PostModel> posts) async {
    final videoUrls = posts
        .where((post) => post.type == PostType.video && post.videoUrl != null)
        .map((post) => post.videoUrl!)
        .toList();
    if (videoUrls.isEmpty) return;
    await VideoCacheService.instance.prefetchMany(videoUrls, limit: 3);
  }

  Future<void> _loadProfileData() async {
    // If userProfile is provided, use it (for viewing other users' profiles)
    if (widget.userProfile != null) {
      setState(() {
        _profile = widget.userProfile;
        _coverPhotoUrl = null;
        _isLoadingProfile = false;
      });
      _loadBadgesAndSocialLinks();
      _loadUserPosts();
      unawaited(_refreshViewedMemberMembership());
      return;
    }

    // For own profile, fetch from API
    if (widget.isOwnProfile) {
      setState(() {
        _isLoadingProfile = true;
        _coverPhotoUrl = null;
      });

      try {
        final result = await _profileService.getProfile();

        if (mounted) {
          if (result['success'] == true) {
            final profileData = _extractProfilePayload(result['data']);
            final forDates = _mergeProfilePayloadForDateLookup(result['data']);

            await AccessControlService.initFromProfile(profileData);

            // Create UserProfile from API data
            setState(() {
              _coverPhotoUrl = _extractCoverPhotoUrl(profileData);
              final bio =
                  profileData['short_bio']?.toString() ??
                  profileData['bio']?.toString() ??
                  profileData['about']?.toString() ??
                  '';

              DateTime? dob;
              final dobRaw =
                  profileData['dob'] ??
                  profileData['date_of_birth'] ??
                  profileData['birth_date'];
              if (dobRaw != null) {
                dob = DateTime.tryParse(dobRaw.toString());
              }

              int? experienceYears;
              final expYearsRaw =
                  profileData['experience_years'] ??
                  profileData['years_of_experience'] ??
                  profileData['experience'];
              if (expYearsRaw is int) {
                experienceYears = expYearsRaw;
              } else if (expYearsRaw != null) {
                experienceYears = int.tryParse(expYearsRaw.toString());
              }

              String? experienceSummary =
                  profileData['experience_summary']?.toString() ??
                  profileData['experienceDescription']?.toString() ??
                  profileData['experience_description']?.toString();

              List<String> skills = const [];
              final skillsRaw = profileData['skills'];
              if (skillsRaw is List) {
                skills = skillsRaw
                    .map((e) => e?.toString().trim())
                    .whereType<String>()
                    .where((s) => s.isNotEmpty)
                    .toList();
              }

              List<String> interests = const [];
              final interestsRaw = profileData['interests'];
              if (interestsRaw is List) {
                interests = interestsRaw
                    .map((e) => e?.toString().trim())
                    .whereType<String>()
                    .where((s) => s.isNotEmpty)
                    .toList();
              }

              _profile = UserProfile(
                id: profileData['id']?.toString() ?? '1',
                fullName:
                    profileData['display_name']?.toString() ??
                    '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'
                        .trim() ??
                    'User',
                username: profileData['username']?.toString() ?? '@user',
                bio: bio,
                avatar: _extractProfilePhotoUrl(profileData),
                location: profileData['location']?.toString(),
                website: profileData['website']?.toString(),
                posts: profileData['posts'] is int
                    ? profileData['posts']
                    : (int.tryParse(profileData['posts']?.toString() ?? '0') ??
                          0),
                connections: profileData['connections'] is int
                    ? profileData['connections']
                    : (int.tryParse(
                            profileData['connections']?.toString() ?? '0',
                          ) ??
                          0),
                badges: profileData['badges'] is int
                    ? profileData['badges']
                    : (int.tryParse(profileData['badges']?.toString() ?? '0') ??
                          0),
                isOwnProfile: widget.isOwnProfile,
                firstName: profileData['first_name']?.toString(),
                lastName: profileData['last_name']?.toString(),
                companyName: profileData['company_name']?.toString(),
                designation: profileData['designation']?.toString(),
                about:
                    (profileData['about'] ?? profileData['bio'])?.toString() ??
                    bio,
                gender: profileData['gender']?.toString(),
                dob: dob,
                experienceYears: experienceYears,
                experienceSummary: experienceSummary,
                skills: skills,
                interests: interests,
                membershipStatus: profileData['membership_status']?.toString(),
                membershipStartsAt: profileData['membership_starts_at'] != null
                    ? DateTime.tryParse(
                        profileData['membership_starts_at'].toString(),
                      )
                    : membershipDateFromProfileMap(forDates, isEnd: false),
                membershipEndsAt: profileData['membership_ends_at'] != null
                    ? DateTime.tryParse(
                        profileData['membership_ends_at'].toString(),
                      )
                    : membershipDateFromProfileMap(forDates, isEnd: true),
              );
              _isLoadingProfile = false;
            });
            assert(() {
              debugPrint(
                'Membership parsed -> start: ${_profile?.membershipStartsAt}, end: ${_profile?.membershipEndsAt}, rawStatus: ${_profile?.membershipStatus}',
              );
              return true;
            }());
            _loadUserPosts();
            // Load actual connection count for own profile
            if (widget.isOwnProfile) {
              _loadConnectionsCount();
              _ensureMembershipPolling();
            }
          } else {
            // If API call fails, use default profile
            setState(() {
              _coverPhotoUrl = null;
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
              _ensureMembershipPolling();
            }
          }
        }
      } catch (e) {
        // On error, use default profile
        if (mounted) {
          setState(() {
            _coverPhotoUrl = null;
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
            _ensureMembershipPolling();
          }
        }
      }
    } else {
      // Default profile for non-own profiles
      setState(() {
        _coverPhotoUrl = null;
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
    final url =
        profileData['profile_photo_url']?.toString() ??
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

  /// Resolves cover image URL from API payload (nested object or flat fields).
  String? _extractCoverPhotoUrl(Map<String, dynamic> profileData) {
    if (profileData['cover_photo'] is Map<String, dynamic>) {
      final coverPhoto = profileData['cover_photo'] as Map<String, dynamic>;
      final url = coverPhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }
    final direct =
        profileData['cover_photo_url']?.toString() ??
        profileData['cover_url']?.toString();
    if (direct != null && direct.isNotEmpty && direct.startsWith('http')) {
      return direct;
    }
    return null;
  }

  double _coverBandHeight(double Function(double) scaleFor) => scaleFor(88);

  Widget _buildProfileAvatar(double Function(double) scaleFor) {
    final double r = scaleFor(40);
    final int clamped = _profile!.completionPercentage.clamp(0, 100);
    final double progress = clamped / 100.0;
    final double stroke = scaleFor(4);
    final double ringPad = scaleFor(3);

    final avatar = _profile!.avatar.startsWith('http')
        ? CircleAvatar(
            radius: r,
            backgroundImage: NetworkImage(_profile!.avatar) as ImageProvider,
            onBackgroundImageError: (exception, stackTrace) {},
          )
        : CircleAvatar(
            radius: r,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _profile!.avatar.startsWith('assets/')
                ? AssetImage(_profile!.avatar)
                : const AssetImage('assets/peersuser.png'),
          );

    return SizedBox(
      width: (r + ringPad + stroke) * 2,
      height: (r + ringPad + stroke) * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: stroke,
            // Always show a full "track" ring even when progress is 0%.
            backgroundColor: AppColor.borderLight,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
            strokeCap: StrokeCap.round,
          ),
          Padding(padding: EdgeInsets.all(ringPad), child: avatar),
        ],
      ),
    );
  }

  Widget _buildProfileCompletionBanner(double Function(double) scaleFor) {
    final int pct = _profile!.completionPercentage.clamp(0, 100);
    final radius = scaleFor(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.backgroundSecondary,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColor.borderLight, width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(10),
          vertical: scaleFor(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(8),
                vertical: scaleFor(5),
              ),
              decoration: const BoxDecoration(
                color: AppColor.primary,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
              child: Text(
                '$pct%',
                style: AppTypography.caption.copyWith(
                  color: AppColor.textOnPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(width: scaleFor(10)),
            Expanded(
              child: Text(
                'Build a Powerful Profile',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: scaleFor(10)),
            _AnimatedPrimaryPillButton(
              label: 'Complete',
              minWidth: scaleFor(92),
              height: scaleFor(34),
              borderRadius: scaleFor(10),
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(10),
                vertical: scaleFor(8),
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
          ],
        ),
      ),
    );
  }

  /// Cover band + avatar overlapping half onto the cover (Stack).
  Widget _buildCoverAvatarStack(
    double Function(double) scaleFor,
    double horizontalPadding,
  ) {
    final double coverH = _coverBandHeight(scaleFor);
    final double r = scaleFor(40);
    // Keep this in sync with `_buildProfileAvatar` so the progress ring
    // is not clipped by the cover/avatar stack sizing.
    final double ringStroke = scaleFor(4);
    final double ringPad = scaleFor(3);
    final double outerR = r + ringPad + ringStroke;
    final double stackH = coverH + outerR;

    final url = _coverPhotoUrl;
    final bool hasUrl = url != null && url.isNotEmpty;

    /// Fixed aspect ratio for cover photos (compact banner)
    /// 16:4 or approximately 4:1 for consistent display
    const double coverAspectRatio = 16 / 4;

    Widget coverLayer;
    if (hasUrl && url.startsWith('http')) {
      coverLayer = Image.network(
        url,
        fit: BoxFit.fitWidth,
        alignment: Alignment.center,
        width: double.infinity,
        height: coverH,
        errorBuilder: (_, __, ___) => ColoredBox(
          color: Colors.grey.shade200,
          child: SizedBox(height: coverH),
        ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            height: coverH,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
      );
    } else if (hasUrl && url.startsWith('assets/')) {
      coverLayer = Image.asset(
        url,
        fit: BoxFit.fitWidth,
        alignment: Alignment.center,
        width: double.infinity,
        height: coverH,
        errorBuilder: (_, __, ___) => ColoredBox(
          color: Colors.grey.shade200,
          child: SizedBox(height: coverH),
        ),
      );
    } else {
      coverLayer = ColoredBox(
        color: Colors.grey.shade200,
        child: SizedBox(height: coverH, width: double.infinity),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: stackH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: coverH,
            child: coverLayer,
          ),
          Positioned(
            top: coverH - outerR,
            left: horizontalPadding,
            child: _buildProfileAvatar(scaleFor),
          ),
        ],
      ),
    );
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
          MaterialPageRoute(
            builder: (context) =>
                const MyConnectionsScreen(showOnlyConnections: true),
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
          MaterialPageRoute(builder: (context) => const LatestUpdatesScreen()),
        );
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

    // From own profile (opened from header or drawer), go back via pop.
    if (context.mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainLayoutScreen()),
        );
      }
    }

    // We handled navigation manually, so don't pop this route.
    return false;
  }

  void _handleLogout() {
    DialogUtils.showLogoutDialog(context);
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
        appBar: SharedAppBar(
          title: Text('Profile'),
          actions: [
            if (widget.isOwnProfile) ...[
              // Edit icon before menu (Instagram style)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(
                  Icons.edit_outlined,
                  color: Colors.black,
                  size: scaleFor(20),
                ),
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          EditProfileScreen(profile: _profile!),
                    ),
                  );
                  if (result == true) {
                    _loadProfileData();
                  }
                },
              ),
              // Menu icon (3 dots)
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(Icons.more_vert, color: Colors.black),
                onSelected: (value) {
                  if (value == 'logout') {
                    _handleLogout();
                  } else if (value == 'blocked_users') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BlockedUsersScreen(),
                      ),
                    );
                  } else if (value == 'invoices') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const InvoiceListScreen(),
                      ),
                    );
                  }
                },
                itemBuilder: (BuildContext context) => [
                  const PopupMenuItem<String>(
                    value: 'invoices',
                    child: Row(
                      children: [
                        Icon(Icons.receipt_long_outlined, color: Colors.black87, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Invoices',
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'blocked_users',
                    child: Row(
                      children: [
                        Icon(Icons.block_outlined, color: Colors.black87, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Blocked Users',
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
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
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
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
                      style: AppTypography.bodyLarge.copyWith(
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
            : SafeArea(
                top: false,
                bottom: false,
                left: false,
                right: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCoverAvatarStack(scaleFor, horizontalPadding),
                    // Profile Header Section - Left Aligned
                    Container(
                      color: Colors.white,
                      width: double.infinity,
                      padding: EdgeInsets.only(bottom: scaleFor(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Name & stats — start at padded left (same as bio)
                                Text(
                                  _profile!.fullName.isNotEmpty
                                      ? _profile!.fullName
                                      : 'User',
                                  textAlign: TextAlign.start,
                                  style: AppTypography.h4.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(height: scaleFor(2)),
                                if ((_profile!.designation != null &&
                                        _profile!.designation!.isNotEmpty) ||
                                    (_profile!.companyName != null &&
                                        _profile!.companyName!.isNotEmpty))
                                  Text(
                                    [
                                      if (_profile!.designation != null &&
                                          _profile!.designation!.isNotEmpty)
                                        _profile!.designation!,
                                      if (_profile!.companyName != null &&
                                          _profile!.companyName!.isNotEmpty)
                                        (_profile!.designation != null &&
                                                _profile!
                                                    .designation!.isNotEmpty)
                                            ? 'at ${_profile!.companyName!}'
                                            : _profile!.companyName!,
                                    ].join(' '),
                                    textAlign: TextAlign.start,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.grey.shade700,
                                    ),
                                  )
                                else if (_profile!.username.isNotEmpty)
                                  Text(
                                    _profile!.username,
                                    textAlign: TextAlign.start,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                SizedBox(height: scaleFor(8)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.center,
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
                                              builder: (context) =>
                                                  const MyConnectionsScreen(
                                                    showOnlyConnections: true,
                                                    initialTabIndex:
                                                        3, // Open Connections tab directly
                                                  ),
                                            ),
                                          ).then((_) {
                                            _loadConnectionsCount();
                                          });
                                        }
                                      },
                                      child: _buildStat(
                                        widget.isOwnProfile
                                            ? (_isLoadingConnections
                                                  ? '...'
                                                  : _totalConnections
                                                        .toString())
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
                                if (widget.isOwnProfile &&
                                    !(_profile!.isComplete)) ...[
                                  SizedBox(height: scaleFor(12)),
                                  _buildProfileCompletionBanner(scaleFor),
                                ],
                                if (widget.isOwnProfile) ...[
                                  SizedBox(height: scaleFor(12)),
                                  _buildReferralSection(scaleFor),
                                ],
                                if (_shouldShowMembershipCard()) ...[
                                  SizedBox(height: scaleFor(12)),
                                  _buildMembershipDetailCard(scaleFor),
                                ],
                                if (_profile!.bio.isNotEmpty) ...[
                                  SizedBox(height: scaleFor(8)),
                                  _ExpandableReadMoreText(
                                    key: ValueKey(
                                      'about_${_profile!.id}_${_profile!.bio.hashCode}',
                                    ),
                                    text: _profile!.bio,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.black87,
                                    ),
                                    maxLinesWhenCollapsed: 2,
                                  ),
                                ],

                                SizedBox(height: scaleFor(8)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: _buildPostsTab(
                        scaleFor: scaleFor,
                        isTablet: isTablet,
                        isLargeTablet: isLargeTablet,
                        height: height,
                      ),
                    ),
                  ],
                ),
              ),
        // bottomNavigationBar: BottomNavBar(
        //   currentIndex: _currentIndex,
        //   onTap: _onTabTapped,
        // ),
      ),
    );
  }

  bool _shouldShowMembershipCard() {
    if (_profile == null) return false;
    final starts = _profile!.membershipStartsAt;
    final ends = _profile!.membershipEndsAt;
    final fromProfile = _profile!.membershipStatus?.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return true;
    if (starts != null || ends != null) return true;
    if (widget.isOwnProfile) {
      final cached = AccessControlService.membershipStatus?.trim();
      return cached != null && cached.isNotEmpty;
    }
    return false;
  }

  String? _effectiveMembershipStatusRaw() {
    if (_profile == null) return null;
    final fromProfile = _profile!.membershipStatus?.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    if (widget.isOwnProfile) {
      return AccessControlService.membershipStatus?.trim();
    }
    return null;
  }

  String _formatMembershipStatusLabel(String raw) {
    return raw
        .split('_')
        .map(
          (w) => w.isEmpty
              ? w
              : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  /// Membership: status row in card.
  Widget _buildMembershipDetailCard(double Function(double) scaleFor) {
    final raw = _effectiveMembershipStatusRaw();
    final displayStatus = raw != null && raw.isNotEmpty
        ? _formatMembershipStatusLabel(raw)
        : '—';
    final showGrow = widget.isOwnProfile && _isFreePeerTier(raw);
    final radius = scaleFor(10);
    final padH = scaleFor(10);
    final padV = scaleFor(6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1, color: AppColor.borderLight),
        SizedBox(height: scaleFor(8)),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColor.backgroundSecondary,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppColor.cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: scaleFor(8),
                offset: Offset(0, scaleFor(2)),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.workspace_premium_outlined,
                      size: scaleFor(16),
                      color: AppColor.primary,
                    ),
                    SizedBox(width: scaleFor(6)),
                    Text(
                      'Membership',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textSecondary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: scaleFor(8)),
                      child: SizedBox(
                        height: scaleFor(14),
                        width: 1,
                        child: ColoredBox(color: AppColor.borderMedium),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        displayStatus,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (showGrow) ...[
                      SizedBox(width: scaleFor(6)),
                      _AnimatedGrowButton(
                        scaleFor: scaleFor,
                        onPressed: () => unawaited(_onGrowPressed()),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInstagramStat(
    String value,
    String label,
    double Function(double) scaleFor,
  ) {
    return GestureDetector(
      onTap: () {
        // Can add navigation to detailed stats
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: AppTypography.title.bold.withColor(Colors.black)),
          SizedBox(height: scaleFor(4)),
          Text(
            label,
            style: AppTypography.labelMedium.withColor(Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildDarkHeaderStat(
    String value,
    String label,
    double Function(double) scaleFor,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTypography.titleSmall.bold.withColor(Colors.white),
        ),
        SizedBox(height: scaleFor(4)),
        Text(
          label,
          style: AppTypography.caption.withColor(Colors.white.withOpacity(0.8)),
        ),
      ],
    );
  }

  Widget _buildStat(
    String value,
    String label,
    double Function(double) scaleFor,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: AppTypography.titleSmall.bold.withColor(Colors.black),
        ),
        SizedBox(height: scaleFor(2)),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.caption.withColor(Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildPostsTab({
    required double Function(double) scaleFor,
    required bool isTablet,
    required bool isLargeTablet,
    required double height,
  }) {
    if (_isLoadingPosts) {
      return _buildPostsGridShimmer(scaleFor, isTablet, isLargeTablet);
    }

    if (_posts.isEmpty) {
      return Padding(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.grid_off_outlined,
              size: scaleFor(40),
              color: Colors.grey.shade400,
            ),
            SizedBox(height: scaleFor(12)),
            Text(
              'No Posts Yet',
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.medium.withColor(
                Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    // Instagram-style grid: 3 columns, no spacing
    final int crossAxisCount = isLargeTablet
        ? 4
        : isTablet
        ? 3
        : 3;

    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
        childAspectRatio: 1,
      ),
      itemCount: _posts.length,
      physics: const AlwaysScrollableScrollPhysics(),
      cacheExtent: 900,
      addAutomaticKeepAlives: true,
      addRepaintBoundaries: true,
      itemBuilder: (context, index) {
        final post = _posts[index];
        return _buildPostGridItem(
          post: post,
          scaleFor: scaleFor,
          key: ValueKey(post.id),
        );
      },
    );
  }

  Widget _buildPostGridItem({
    required PostModel post,
    required double Function(double) scaleFor,
    Key? key,
  }) {
    return Material(
      key: key,
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          // Navigate to post detail and wait for result
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PostDetailScreen(post: post),
            ),
          );

          // If post was deleted (result is true), refresh the posts list
          if (result == true && mounted) {
            _loadUserPosts();
          }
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
                    Container(color: Colors.black87),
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

  Widget _buildPostsGridShimmer(
    double Function(double) scaleFor,
    bool isTablet,
    bool isLargeTablet,
  ) {
    final int crossAxisCount = isLargeTablet
        ? 4
        : isTablet
        ? 3
        : 3;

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
            border: Border.all(color: Colors.grey.shade200, width: 1),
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
                      style: AppTypography.titleSmall.bold.withColor(
                        AppColor.headingtext,
                      ),
                    ),
                    SizedBox(height: scaleFor(8)),
                    Text(
                      'Article description and summary text goes here...',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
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

  Widget _buildCredentialListItem(
    String title,
    String description,
    String imagePath,
    String badge,
    double Function(double) scaleFor,
  ) {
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
              child: Image.asset(imagePath, fit: BoxFit.cover),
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
                  style: AppTypography.cardTitle.bold.withColor(
                    AppColor.headingtext,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: scaleFor(4)),
                Text(
                  description,
                  style: AppTypography.caption.withColor(
                    AppColor.textSecondary,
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
                style: AppTypography.body.bold.withColor(Colors.white),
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
    final int crossAxisCount = isLargeTablet
        ? 4
        : isTablet
        ? 3
        : 3;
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
                border: Border.all(color: Colors.grey.shade300, width: 0.5),
              ),
              child: Image.asset('assets/unity.png', fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSocialLinkChip(
    String label,
    IconData icon,
    String url,
    double Function(double) scaleFor,
  ) {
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
            border: Border.all(color: AppColor.borderLight, width: 1),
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
                style: AppTypography.caption.semiBold.withColor(
                  AppColor.headingtext,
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
    return SafeArea(
      top: false,
      bottom: false,
      left: false,
      right: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Header Shimmer - Left Aligned
            Padding(
              padding: EdgeInsets.only(bottom: verticalPadding),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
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
                                    padding: EdgeInsets.only(
                                      right: scaleFor(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                  ],
                ),
              ),
            ),

            // Posts Grid Shimmer (Instagram style - 3 columns, no spacing)
            SizedBox(
              height:
                  height *
                  (isLargeTablet
                      ? 0.6
                      : isTablet
                      ? 0.55
                      : 0.5),
              child: GridView.builder(
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isLargeTablet
                      ? 4
                      : isTablet
                      ? 3
                      : 3,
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
      ),
    );
  }

  Future<void> _loadReferralCode() async {
    if (!mounted) return;
    print('Referral: _loadReferralCode called');
    setState(() => _isLoadingReferral = true);
    try {
      final response = await _apiService.post(
        '/referrals/generate',
        body: null,
        requiresAuth: true,
      );
      print('Referral: Load status: ${response.statusCode}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          if (mounted) {
            setState(() {
              _myReferralCode = data['data']['referral_code'];
              _myReferralLink = data['data']['referral_link'];
            });
          }
        }
      }
    } catch (e) {
      print('Referral: Error in load: $e');
    }
    if (mounted) setState(() => _isLoadingReferral = false);
  }

  Future<void> _generateReferralCode() async {
    if (!mounted) return;
    print('Referral: _generateReferralCode called');
    setState(() => _isGeneratingCode = true);
    try {
      print('Referral: sending POST to /referrals/generate');
      final response = await _apiService.post(
        '/referrals/generate',
        body: null,
        requiresAuth: true,
      );
      print('Referral: Response Status Code: ${response.statusCode}');
      print('Referral: Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        print("data-------------------: $data");
        if (data['success'] == true && data['data'] != null) {
          if (mounted) {
            setState(() {
              _myReferralCode = data['data']['referral_code'];
              _myReferralLink = data['data']['referral_link'];
            });
          }
          final snackBar = SnackBar(
            content: const Text('Referral code generated successfully!'),
            backgroundColor: AppColor.buttonbackgroundcolor,
          );
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(snackBar);
        } else {
          print('Referral: success was false or data was null');
        }
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        print('Referral: API error: $errorMsg');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to generate code: $errorMsg')),
          );
        }
      }
    } catch (e) {
      print('Referral: Exception during generation: $e');
      if (mounted) {
        final snackBar = SnackBar(
          content: Text('Error generating code: $e'),
          backgroundColor: Colors.red,
        );
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
      }
    }
    if (mounted) setState(() => _isGeneratingCode = false);
  }

  Widget _buildReferralSection(double Function(double) scaleFor) {
    final hasCode = _myReferralCode != null && _myReferralCode!.isNotEmpty;

    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      padding: EdgeInsets.all(scaleFor(12)),
      decoration: BoxDecoration(
        color: AppColor.backgroundSecondary,
        borderRadius: BorderRadius.circular(scaleFor(10)),
        border: Border.all(color: AppColor.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: scaleFor(8),
            offset: Offset(0, scaleFor(2)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.share_outlined,
                size: scaleFor(16),
                color: AppColor.primary,
              ),
              SizedBox(width: scaleFor(8)),
              Text(
                'Referral Code',
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: scaleFor(12)),
          if (_isLoadingReferral && _myReferralCode == null)
            const Center(child: CircularProgressIndicator())
          else if (!hasCode)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isGeneratingCode ? null : _generateReferralCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(scaleFor(8)),
                  ),
                ),
                child: _isGeneratingCode
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Generate Referral Code',
                        style: TextStyle(color: Colors.white),
                      ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: scaleFor(12),
                      vertical: scaleFor(10),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(scaleFor(8)),
                      border: Border.all(color: AppColor.borderLight),
                    ),
                    child: Text(
                      _myReferralCode!,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColor.primary,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: scaleFor(8)),
                IconButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _myReferralCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Code copied to clipboard')),
                    );
                  },
                  icon: Icon(
                    Icons.copy,
                    size: scaleFor(20),
                    color: AppColor.textSecondary,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: BorderSide(color: AppColor.borderLight),
                  ),
                ),
                SizedBox(width: scaleFor(8)),
                IconButton(
                  onPressed: () {
                    if (_myReferralLink != null) {
                      Share.share(
                        'Join Peers Unity using my referral code: $_myReferralCode\nLink: $_myReferralLink',
                      );
                    }
                  },
                  icon: Icon(
                    Icons.share,
                    size: scaleFor(20),
                    color: AppColor.textSecondary,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: BorderSide(color: AppColor.borderLight),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// **Grow** CTA with layered motion: scale, glow, color breathe, icon wiggle.
/// Honors reduced-motion / disabled system animations.
class _AnimatedGrowButton extends StatefulWidget {
  const _AnimatedGrowButton({required this.scaleFor, required this.onPressed});

  final double Function(double) scaleFor;
  final VoidCallback onPressed;

  @override
  State<_AnimatedGrowButton> createState() => _AnimatedGrowButtonState();
}

class _AnimatedGrowButtonState extends State<_AnimatedGrowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _shadowBlur;
  late final Animation<double> _shadowAlpha;
  late final Animation<double> _iconAngle;
  late final Animation<double> _colorMix;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic);
    _scale = Tween<double>(begin: 1.0, end: 1.04).animate(curved);
    _shadowBlur = Tween<double>(begin: 4.0, end: 16.0).animate(curved);
    _shadowAlpha = Tween<double>(begin: 0.18, end: 0.42).animate(curved);
    _iconAngle = Tween<double>(begin: -0.11, end: 0.11).animate(curved);
    _colorMix = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      _ctrl.stop();
      _ctrl.value = 0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sf = widget.scaleFor;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(sf(10));

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final scale = reduceMotion ? 1.0 : _scale.value;
        final blur = reduceMotion ? 6.0 : _shadowBlur.value;
        final alpha = reduceMotion ? 0.24 : _shadowAlpha.value;
        final angle = reduceMotion ? 0.0 : _iconAngle.value;
        final mix = reduceMotion ? 0.0 : _colorMix.value;

        final fill = Color.lerp(
          AppColor.buttonbackgroundcolor,
          AppColor.primaryLight,
          mix * 0.22,
        )!;

        return Transform.scale(
          scale: scale,
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: alpha),
                  blurRadius: blur,
                  spreadRadius: blur * 0.1,
                  offset: Offset(0, blur * 0.3),
                ),
                BoxShadow(
                  color: AppColor.primaryLight.withValues(alpha: alpha * 0.45),
                  blurRadius: blur * 0.55,
                  offset: Offset.zero,
                ),
              ],
            ),
            child: Material(
              color: fill,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onPressed,
                borderRadius: radius,
                splashColor: Colors.white.withValues(alpha: 0.22),
                highlightColor: Colors.white.withValues(alpha: 0.12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: sf(30)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sf(9),
                      vertical: sf(5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: angle,
                          child: Icon(
                            Icons.trending_up_rounded,
                            size: sf(15),
                            color: AppColor.textOnPrimary,
                          ),
                        ),
                        SizedBox(width: sf(5)),
                        Text(
                          'Grow',
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColor.textOnPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact primary button with subtle pulse (honors reduced motion).
class _AnimatedPrimaryPillButton extends StatefulWidget {
  const _AnimatedPrimaryPillButton({
    required this.label,
    required this.onPressed,
    required this.minWidth,
    required this.height,
    required this.borderRadius,
    required this.padding,
  });

  final String label;
  final FutureOr<void> Function() onPressed;
  final double minWidth;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  State<_AnimatedPrimaryPillButton> createState() =>
      _AnimatedPrimaryPillButtonState();
}

class _AnimatedPrimaryPillButtonState extends State<_AnimatedPrimaryPillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _breath;
  late final Animation<double> _glow;
  bool _busy = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic);
    _breath = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _glow = Tween<double>(begin: 0.10, end: 0.28).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      _ctrl.stop();
      _ctrl.value = 0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _handlePress() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _pressed = true;
    });
    try {
      await widget.onPressed();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pressed = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = reduceMotion ? 0.0 : _breath.value;
        final glowA = reduceMotion ? 0.16 : _glow.value;
        final scale = reduceMotion
            ? 1.0
            : (_pressed ? 0.965 : (1.0 + (t * 0.018)));

        final c1 = Color.lerp(AppColor.primary, AppColor.primaryLight, t)!;
        final c2 = Color.lerp(AppColor.primaryDark, AppColor.primary, t)!;
        final shineX = reduceMotion ? 0.0 : (-1.2 + (t * 2.4));
        return Transform.scale(
          scale: scale,
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(
                    alpha: (glowA + 0.06).clamp(0.0, 0.45),
                  ),
                  blurRadius: 20,
                  spreadRadius: 1,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Listener(
              onPointerDown: (_) {
                if (!_busy) setState(() => _pressed = true);
              },
              onPointerUp: (_) {
                if (mounted) setState(() => _pressed = false);
              },
              onPointerCancel: (_) {
                if (mounted) setState(() => _pressed = false);
              },
              child: SizedBox(
                height: widget.height,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _busy
                            ? [
                                AppColor.primary.withValues(alpha: 0.70),
                                AppColor.primaryDark.withValues(alpha: 0.70),
                              ]
                            : [c1, c2],
                      ),
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                    ),
                    child: Stack(
                      children: [
                        if (!reduceMotion)
                          Positioned.fill(
                            child: FractionalTranslation(
                              translation: Offset(shineX, 0),
                              child: Transform.rotate(
                                angle: -0.35,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.0),
                                        Colors.white.withValues(alpha: 0.22),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                      stops: const [0.0, 0.5, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SizedBox(
                          width: widget.minWidth,
                          height: widget.height,
                          child: InkWell(
                            onTap: _busy ? null : _handlePress,
                            splashColor: Colors.white.withValues(alpha: 0.18),
                            highlightColor: Colors.white.withValues(
                              alpha: 0.10,
                            ),
                            child: Padding(
                              padding: widget.padding,
                              child: Center(
                                child: _busy
                                    ? SizedBox(
                                        width: widget.height * 0.55,
                                        height: widget.height * 0.55,
                                        child: const CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                AppColor.textOnPrimary,
                                              ),
                                        ),
                                      )
                                    : Text(
                                        widget.label,
                                        style: AppTypography.labelMedium
                                            .copyWith(
                                              color: AppColor.textOnPrimary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Collapses long about/bio text to [maxLinesWhenCollapsed] with **Read more** / **Read less**.
class _ExpandableReadMoreText extends StatefulWidget {
  const _ExpandableReadMoreText({
    super.key,
    required this.text,
    required this.style,
    this.maxLinesWhenCollapsed = 2,
  });

  final String text;
  final TextStyle style;
  final int maxLinesWhenCollapsed;

  @override
  State<_ExpandableReadMoreText> createState() =>
      _ExpandableReadMoreTextState();
}

class _ExpandableReadMoreTextState extends State<_ExpandableReadMoreText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant _ExpandableReadMoreText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }

    final textDir = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0) {
          return Text(text, style: widget.style, textAlign: TextAlign.start);
        }

        final painter = TextPainter(
          text: TextSpan(text: text, style: widget.style),
          textDirection: textDir,
          maxLines: widget.maxLinesWhenCollapsed,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: maxW);

        final needsReadMore = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: widget.style,
              textAlign: TextAlign.start,
              maxLines: _expanded ? null : widget.maxLinesWhenCollapsed,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
            ),
            if (needsReadMore) ...[
              SizedBox(height: _scaleForReadMore(context, 4)),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    _expanded ? 'Read less' : 'Read more',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.buttonbackgroundcolor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  double _scaleForReadMore(BuildContext context, double base) {
    final w = MediaQuery.sizeOf(context).width;
    return base * (w / 375).clamp(0.85, 1.3);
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
