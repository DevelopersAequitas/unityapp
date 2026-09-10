import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/features/menu/presentation/screens/menu_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/presentation/screens/activity_summary_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_views_history_screen.dart';
import 'package:unity/features/profile/presentation/widgets/profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/profile_completion_banner.dart';
import 'package:unity/features/profile/presentation/widgets/profile_views_row.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/features/profile/presentation/widgets/profile_extensive_info.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/profile/presentation/widgets/profile_shimmer.dart';
import 'package:unity/features/profile/presentation/widgets/profile_membership_row.dart';
import 'package:unity/features/profile/presentation/widgets/profile_connection_buttons.dart';
import 'package:unity/features/profile/presentation/widgets/profile_circles_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_referral_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_social_links_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_testimonials_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_collab_preferences.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/followers_list_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/milestones/presentation/screens/coin_milestones_screen.dart';
import 'package:unity/features/profile/presentation/widgets/profile_certificate_row.dart';
import 'package:unity/features/profile/presentation/screens/global_peer_certificate_screen.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/screen/edit_post_screen.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/profile_model.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/features/profile/presentation/screens/digital_id_card_screen.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/utils/media_url_utils.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwnProfile;
  final String? userId;
  final ProfileEntity? userProfile;
  final VoidCallback? onConnectionStatusChanged;

  const ProfileScreen({
    super.key,
    this.isOwnProfile = true,
    this.userId,
    this.userProfile,
    this.onConnectionStatusChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  static const double _kHorizontalPadding = 16.0;
  final GlobalKey _shareKey = GlobalKey();

  final bool _isDownloading = false;
  bool _isExiting = false;
  bool _isNavigatingAway = false;
  bool _isPushingMenu = false;
  double _horizontalDragDistance = 0.0;

  List<dynamic> _creatives = [];
  bool _isLoadingCreatives = false;
  String? _creativesError;
  final PostService _postService = PostService();

  final Map<String, bool> _likedStates = {};
  final Map<String, int> _likeCounts = {};
  final Map<String, int> _commentCounts = {};

  double _scaleFor(double val) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 600) return val * 1.25;
    if (w >= 400) return val;
    return val * 0.85;
  }

  void _openMenuScreen() async {
    if (!widget.isOwnProfile ||
        !AppConfigService.instance.isFeatureEnabled('menu')) {
      return;
    }
    if (_isPushingMenu || !mounted) return;
    _isPushingMenu = true;
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MenuScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
    _isPushingMenu = false;
  }

  Future<void> _fetchCreatives() async {
    if (!mounted) return;
    setState(() {
      _isLoadingCreatives = true;
      _creativesError = null;
    });
    try {
      final result = await _postService.fetchActivityCreatives();
      if (!mounted) return;
      if (result['success'] == true) {
        setState(() {
          _creatives = result['items'] as List<dynamic>? ?? [];
          _isLoadingCreatives = false;
        });
      } else {
        setState(() {
          _creativesError = result['message'] ?? 'Failed to load creatives';
          _isLoadingCreatives = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creativesError = e.toString();
        _isLoadingCreatives = false;
      });
    }
  }

  PostModel _mapCreativeToPost(dynamic creative, ProfileEntity profile) {
    String? imageUrl;
    String title = 'Creative';
    String? description;
    String? dateStr;
    int likesCount = 0;
    int commentsCount = 0;
    String id = creative.hashCode.toString();
    bool isLiked = false;

    if (creative is Map) {
      id = creative['id']?.toString() ?? creative.hashCode.toString();
      imageUrl =
          creative['creative_url']?.toString() ??
          creative['creative_image']?.toString() ??
          creative['creative_image_url']?.toString() ??
          creative['image_url']?.toString() ??
          creative['image']?.toString();

      if (imageUrl == null || imageUrl.isEmpty) {
        final meta = creative['meta'];
        if (meta is Map) {
          imageUrl =
              meta['creative_image']?.toString() ??
              meta['image_url']?.toString();
        }
      }

      title = creative['title']?.toString() ?? 'Creative';
      description =
          creative['description']?.toString() ??
          creative['caption']?.toString();
      dateStr =
          creative['created_at']?.toString() ??
          creative['date']?.toString() ??
          creative['posted_at']?.toString();

      final rawLikes = creative['likes_count'] ?? creative['likes'];
      if (rawLikes is int) likesCount = rawLikes;
      final rawComments = creative['comments_count'] ?? creative['comments'];
      if (rawComments is int) commentsCount = rawComments;

      isLiked = creative['is_liked'] == true || creative['isLiked'] == true;
    }

    String content = title;
    if (description != null && description.isNotEmpty) {
      if (content.isNotEmpty) {
        content += '\n$description';
      } else {
        content = description;
      }
    }

    DateTime timestamp = DateTime.now();
    if (dateStr != null && dateStr.isNotEmpty) {
      try {
        timestamp = DateTime.parse(dateStr);
      } catch (_) {}
    }

    return PostModel(
      id: id,
      userId: profile.id,
      userName: profile.fullName,
      userAvatar: profile.avatar,
      content: content,
      timestamp: timestamp,
      type: PostType.image,
      imageUrl: imageUrl,
      likes: likesCount,
      comments: commentsCount,
      isLiked: isLiked,
      commentList: const [],
      medalRank: profile.medalRank,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isOwnProfile) {
      _fetchCreatives();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh profile data when app returns to foreground
      if (mounted) {
        context.read<ProfileBloc>().add(
          LoadProfileEvent(isOwnProfile: widget.userId == null),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Trigger initial load if needed
    final bloc = context.read<ProfileBloc>();
    if (bloc.state is ProfileInitial) {
      bloc.add(const LoadProfileEvent(isOwnProfile: true));
    }

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, currentState) {
        bool isIncomplete = false;
        if (currentState is ProfileSuccess) {
          final p = currentState.profile;
          if (widget.isOwnProfile) {
            isIncomplete = p.completionPercentage < 50;
          }
          debugPrint('''
-----------------------------------------------------------
[ProfileScreen] Loaded Profile Data:
ID: ${p.id}
Name: ${p.fullName} (${p.firstName} ${p.lastName})
Email: ${p.email} | Phone: ${p.phone}
Company: ${p.companyName} | Designation: ${p.designation}
Business Type (Main Category): ${p.businessType}
Main Business Category ID: ${p.mainBusinessCategoryId}
Business Category ID: ${p.businessCategoryId}
Business Sub Category: ${p.businessSubCategory}
Location: ${p.city}, ${p.state}, ${p.country}
DOB: ${p.dob} | Gender: ${p.gender}
-----------------------------------------------------------
''');
        }

        return PopScope(
          canPop: !isIncomplete || _isNavigatingAway,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            if (_isExiting || _isNavigatingAway) return;

            final bool? shouldExit = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: AppColor.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: const Text(
                  'Your Peers Are Looking For You',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                content: const Text(
                  'A complete profile helps the right entrepreneurs find you, trust you, and collaborate with you. It takes 2 minutes and it could change your next business conversation.',
                  style: TextStyle(fontWeight: FontWeight.w200, fontSize: 16),
                ),
                actions: [
                  Row(
                    children: [
                      PrimaryPillButton(
                        onPressed: () => Navigator.pop(context, false),
                        label: 'Complete Now',
                      ),
                      Spacer(),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isExiting = true;
                            _isNavigatingAway = true;
                          });
                          Navigator.pop(context, true);
                        },
                        child: Text(
                          'Later',
                          style: TextStyle(color: AppColor.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );

            if (!context.mounted) return;

            if (shouldExit == true) {
              if (context.mounted) {
                Navigator.pop(context);
              }
            } else if (shouldExit == false) {
              // User clicked "Complete Profile"
              if (currentState is ProfileSuccess) {
                _onEditProfile(currentState.profile);
              }
            }
          },
          child: Container(
            decoration: BoxDecoration(gradient: AppColor.screenGradient),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (details) {
                _horizontalDragDistance += details.primaryDelta ?? 0;
              },
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                // Left swipe (right-to-left) has negative velocity / delta
                if (velocity < -250 || _horizontalDragDistance < -60) {
                  _openMenuScreen();
                }
                _horizontalDragDistance = 0.0;
              },
              onHorizontalDragCancel: () {
                _horizontalDragDistance = 0.0;
              },
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: SharedAppBar(
                  titleText: 'Profile',
                  // isTransparent: true,
                  useRoundedCorners: false,
                  leading: IconButton(
                    tooltip: "Back",
                    icon: const Icon(Iconsax.arrow_left_2),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  actions: [
                    if (widget.isOwnProfile &&
                        AppConfigService.instance.isFeatureEnabled(
                          'all_activities',
                        ))
                      BlocBuilder<ProfileBloc, ProfileState>(
                        builder: (context, profileState) {
                          return IconButton(
                            tooltip: "Activities Summary",
                            icon: Icon(
                              Iconsax.status_up, // Modern stats/activity icon
                              color: AppColor.textPrimary,
                              size: 24,
                            ),
                            onPressed: () {
                              if (profileState is ProfileSuccess &&
                                  profileState.activitySummary != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ActivitySummaryScreen(
                                      summary: profileState.activitySummary!,
                                      displayName: profileState.profile.fullName,
                                    ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Activity summary loading...'),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    if (widget.isOwnProfile &&
                        AppConfigService.instance.isFeatureEnabled('menu'))
                      BlocBuilder<HomeBloc, HomeState>(
                        builder: (context, homeState) {
                          final count = homeState.meetingRequestsCount;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              IconButton(
                                tooltip: AppConfigService.instance.translate(
                                  'menu',
                                  'Menu',
                                ),
                                icon: Icon(
                                  Iconsax.menu_1,
                                  color: AppColor.textPrimary,
                                  size: 24,
                                ),
                                onPressed: _openMenuScreen,
                              ),
                              if (count > 0)
                                Positioned(
                                  right: 8,
                                  top: 8,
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
                                      count > 9 ? '9+' : count.toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
                body: BlocConsumer<ProfileBloc, ProfileState>(
                  listener: (context, state) {
                    if (state is ProfileError) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(state.message)));
                    }
                  },
                  builder: (context, state) {
                    if (state is ProfileLoading) {
                      return ProfileShimmer(scaleFor: _scaleFor);
                    }

                    if (state is ProfileSuccess) {
                      return Stack(
                        children: [
                          if (state.isDownloadingImage || _isDownloading)
                            Positioned(
                              left: -9999, // Off-screen
                              child: RepaintBoundary(
                                key: _shareKey,
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    40.0,
                                  ), // Prevent shadow cutoff
                                  child: ProfileShareCard(
                                    profile: state.profile,
                                    connectionsOverride: state.totalConnections,
                                    isSimplified: true,
                                  ),
                                ),
                              ),
                            ),
                          _buildProfileContent(context, state),
                          if (state.isDownloadingImage || _isDownloading)
                            Container(
                              color: Colors.black.withValues(alpha: 0.3),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      );
                    }

                    return ErrorStateView(
                      onRetry: () {
                        context.read<ProfileBloc>().add(
                          LoadProfileEvent(isOwnProfile: widget.userId == null),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileContent(BuildContext context, ProfileSuccess state) {
    final profile = state.profile;
    final mediaPosts = state.posts.where((post) {
      final hasImage = post.imageUrl != null && post.imageUrl!.isNotEmpty;
      final hasVideo = post.videoUrl != null && post.videoUrl!.isNotEmpty;
      return hasImage || hasVideo;
    }).toList();

    final List<PostModel> mergedList = [];
    mergedList.addAll(mediaPosts);
    if (widget.isOwnProfile && _creatives.isNotEmpty) {
      for (final creative in _creatives) {
        mergedList.add(_mapCreativeToPost(creative, profile));
      }
    }
    mergedList.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return RefreshIndicator(
      onRefresh: () async {
        context.read<ProfileBloc>().add(
          LoadProfileEvent(isOwnProfile: widget.userId == null),
        );
        if (widget.isOwnProfile) {
          await _fetchCreatives();
        }
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileHeader(
              coverUrl: MediaUrlUtils.resolveMediaUrl(profile.coverPhotoId),
              userId: profile.id,
              avatarUrl: MediaUrlUtils.resolveMediaUrl(profile.avatar),
              fullName: profile.fullName,
              designation: profile.designation,
              companyName: profile.companyName,
              category: (profile.businessSubCategory != null && profile.businessSubCategory!.trim().isNotEmpty)
                  ? profile.businessSubCategory!.trim()
                  : (profile.businessType != null && profile.businessType!.trim().isNotEmpty)
                      ? profile.businessType!.trim()
                      : profile.businessCategoryId,
              completionPercentage: profile.completionPercentage,
              medalRank: profile.medalRank,
              isVerifiedPeer: profile.isVerifiedPeer,
              posts:
                  mediaPosts.length +
                  (widget.isOwnProfile ? _creatives.length : 0),
              connections: state.totalConnections,
              followers: state.totalFollowers,
              badges: profile.badges,
              coinsBalance: profile.coinsBalance,
              lifeImpactedCount: profile.lifeImpactedCount,
              referrals:
                  state.activitySummary?.activities
                      .firstWhere(
                        (a) => a.key == 'referrals',
                        orElse: () => const ActivityItemEntity(
                          key: 'referrals',
                          label: 'Referrals',
                          count: 0,
                        ),
                      )
                      .count ??
                  0,
              p2pMeetings:
                  state.activitySummary?.activities
                      .firstWhere(
                        (a) =>
                            a.key.toLowerCase().contains('p2p') ||
                            a.label.toLowerCase().contains('p2p') ||
                            a.key.toLowerCase().contains('meeting') ||
                            a.label.toLowerCase().contains('meeting'),
                        orElse: () => const ActivityItemEntity(
                          key: 'p2p_meetings',
                          label: 'P2P Meetings',
                          count: 0,
                        ),
                      )
                      .count ??
                  0,
              businessDeals:
                  state.activitySummary?.activities
                      .firstWhere(
                        (a) =>
                            a.key.toLowerCase().contains('business') ||
                            a.label.toLowerCase().contains('business') ||
                            a.key.toLowerCase().contains('deal') ||
                            a.label.toLowerCase().contains('deal') ||
                            a.key.toLowerCase().contains('thank') ||
                            a.label.toLowerCase().contains('thank'),
                        orElse: () => const ActivityItemEntity(
                          key: 'business_deals',
                          label: 'Business Deals',
                          count: 0,
                        ),
                      )
                      .count ??
                  0,
              testimonials:
                  state.activitySummary?.activities
                      .firstWhere(
                        (a) =>
                            a.key.toLowerCase().contains('testimonial') ||
                            a.label.toLowerCase().contains('testimonial'),
                        orElse: () => const ActivityItemEntity(
                          key: 'testimonials',
                          label: 'Testimonials',
                          count: 0,
                        ),
                      )
                      .count ??
                  0,
              location: profile.location,
              city: profile.city,
              state: profile.state,
              country: profile.country,
              timezone: profile.timezone,
              horizontalPadding: _kHorizontalPadding,
              scaleFor: _scaleFor,
              isLoadingConnections: state.isLoadingConnections,
              isOwnProfile: widget.isOwnProfile,
              onEditProfile: () => _onEditProfile(profile),
              onShareProfile: () =>
                  _showShareCardDialog(profile, state.totalConnections),
              onFollowersTap: () {
                // Log followers button press
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'followers_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FollowersListScreen(
                      userId: profile.id,
                      userName: profile.fullName,
                    ),
                  ),
                );
              },
              onConnectionsTap: () {
                // Log connections button press
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'connections_button',
                  screenName: 'ProfileScreen',
                );
                final peersState = context.read<PeersBloc>().state;
                final connections = (peersState is PeersLoaded)
                    ? peersState.connections
                    : <dynamic>[];
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (newContext) => BlocProvider.value(
                      value: context.read<PeersBloc>(),
                      child: PeersListScreen(
                        title: 'My Connections',
                        items: connections,
                      ),
                    ),
                  ),
                );
              },
              onLivesImpactTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'lives_impact_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LifeImpactHistoryScreen(),
                  ),
                );
              },
              onCoinsTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'coins_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CoinsScreen()),
                );
              },
              onBadgesTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'badges_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CoinMilestonesScreen(userId: profile.id),
                  ),
                );
              },
              onP2pMeetingsTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'p2p_meetings_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const P2PMeetingsScreen(),
                  ),
                );
              },
              onReferralsTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'referrals_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReferralsScreen(),
                  ),
                );
              },
              onBusinessDealsTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'business_deals_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BusinessDealsScreen(),
                  ),
                );
              },
              onTestimonialsTap: () {
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'testimonials_button',
                  screenName: 'ProfileScreen',
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TestimonialsScreen(),
                  ),
                );
              },
              onAvatarTap: () {
                // Log avatar tap button press
                FirebaseAnalyticsService.logButtonPress(
                  buttonId: 'avatar_tap',
                  screenName: 'ProfileScreen',
                );
                if (profile.avatar.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FullScreenImageViewer(
                        imageUrl: profile.avatar,
                        heroTag: 'profile_${profile.id}',
                      ),
                    ),
                  );
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _kHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ProfileInfoSection(
                  //   profile: profile,
                  //   scaleFor: _scaleFor,
                  // ),
                  // SizedBox(height: _scaleFor(16)),
                  if (widget.isOwnProfile &&
                      profile.completionPercentage < 100) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileCompletionBanner(
                      completionPercentage: profile.completionPercentage,
                      scaleFor: _scaleFor,
                      onCompletePressed: () => _onEditProfile(profile),
                    ),
                  ],
                  SizedBox(height: _scaleFor(16)),
                  ProfileMembershipRow(
                    profile: profile,
                    referralCode: widget.isOwnProfile
                        ? (state.referralCode ?? profile.referralCode)
                        : null,
                    scaleFor: _scaleFor,
                    onRenewPressed: widget.isOwnProfile
                        ? () => _showSubscriptionPlans(context)
                        : null,
                  ),
                  if (widget.isOwnProfile &&
                      AppConfigService.instance.isFeatureEnabled(
                        'leadership_certificate',
                      ) &&
                      (profile.membershipStatus?.toLowerCase() == 'member' ||
                          profile.membershipStatus?.toLowerCase() == 'active' ||
                          (profile.membershipEndsAt != null &&
                              profile.membershipEndsAt!.isAfter(
                                DateTime.now(),
                              )))) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileCertificateRow(
                      profile: profile,
                      scaleFor: _scaleFor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                GlobalPeerCertificateScreen(profile: profile),
                          ),
                        );
                      },
                    ),
                  ],
                  if (widget.isOwnProfile) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileViewsRow(
                      scaleFor: _scaleFor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const ProfileViewsHistoryScreen(),
                          ),
                        );
                      },
                    ),
                    if (AppConfigService.instance.isFeatureEnabled(
                      'referrals',
                    )) ...[
                      SizedBox(height: _scaleFor(16)),
                      ProfileReferralSection(
                        referralCode:
                            state.referralCode ?? profile.referralCode,
                        scaleFor: _scaleFor,
                      ),
                    ],
                  ],

                  if (profile.joinedCircles.isNotEmpty &&
                      AppConfigService.instance.isFeatureEnabled(
                        'circles',
                      )) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileCirclesSection(
                      circles: profile.joinedCircles,
                      scaleFor: _scaleFor,
                      isOwnProfile: widget.isOwnProfile,
                    ),
                  ],
                  SizedBox(height: _scaleFor(16)),
                  ProfileExtensiveInfo(profile: profile, scaleFor: _scaleFor),
                  if (AppConfigService.instance.isFeatureEnabled(
                        'collab_preferences',
                      ) &&
                      (profile.willingToMentor ||
                          profile.openToCrossCityCollaboration ||
                          profile.openToSpeakingAtEvents)) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileCollabPreferences(
                      willingToMentor: profile.willingToMentor,
                      openToCrossCityCollaboration:
                          profile.openToCrossCityCollaboration,
                      openToSpeakingAtEvents: profile.openToSpeakingAtEvents,
                      scaleFor: _scaleFor,
                    ),
                  ],
                  if (!widget.isOwnProfile) ...[
                    SizedBox(height: _scaleFor(16)),
                    ProfileConnectionButtons(
                      profile: profile,
                      scaleFor: _scaleFor,
                    ),
                  ],
                  SizedBox(height: _scaleFor(16)),
                  ProfileSocialLinksSection(
                    profile: profile,
                    scaleFor: _scaleFor,
                  ),
                ],
              ),
            ),
            ProfileTestimonialsSection(
              userId: profile.id,
              isOwnProfile: widget.isOwnProfile,
              scaleFor: _scaleFor,
            ),
            if (AppConfigService.instance.isFeatureEnabled('user_posts')) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _kHorizontalPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: _scaleFor(24)),
                    Text(
                      AppConfigService.instance
                          .translate('posts', 'Posts')
                          .toUpperCase(),
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textTertiary,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (state.isLoadingPosts ||
                  (widget.isOwnProfile &&
                      _isLoadingCreatives &&
                      mergedList.isEmpty))
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_creativesError != null &&
                  widget.isOwnProfile &&
                  mergedList.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _kHorizontalPadding,
                  ),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: _scaleFor(24)),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Text(
                          _creativesError!,
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: _scaleFor(14),
                          ),
                        ),
                        SizedBox(height: _scaleFor(12)),
                        ElevatedButton(
                          onPressed: _fetchCreatives,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (mergedList.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _kHorizontalPadding,
                  ),
                  child: Container(
                    height: _scaleFor(160),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.grid_off_outlined,
                          size: _scaleFor(48),
                          color: AppColor.textTertiary.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: _scaleFor(12)),
                        Text(
                          'No Posts Yet',
                          style: TextStyle(
                            color: AppColor.textTertiary,
                            fontSize: _scaleFor(14),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: mergedList.length,
                  itemBuilder: (context, index) {
                    final post = mergedList[index];
                    final isLiked = _likedStates[post.id] ?? post.isLiked;
                    final likesCount = _likeCounts[post.id] ?? post.likes;
                    final commentsCount =
                        _commentCounts[post.id] ?? post.comments;

                    final displayPost = post.copyWith(
                      isLiked: isLiked,
                      likes: likesCount,
                      comments: commentsCount,
                    );

                    return PostCard(
                      post: displayPost,
                      onLike: () {
                        final currentLiked =
                            _likedStates[post.id] ?? post.isLiked;
                        final newLiked = !currentLiked;
                        final currentLikes = _likeCounts[post.id] ?? post.likes;
                        final newLikes = newLiked
                            ? currentLikes + 1
                            : (currentLikes > 0 ? currentLikes - 1 : 0);

                        setState(() {
                          _likedStates[post.id] = newLiked;
                          _likeCounts[post.id] = newLikes;
                        });

                        context.read<PostFeedBloc>().add(
                          ToggleLikeEvent(
                            postId: post.id,
                            isLiked: currentLiked,
                          ),
                        );
                      },
                      onComment: () async {
                        final updatedPost =
                            await showModalBottomSheet<PostModel>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) =>
                                  CommentBottomSheet(post: displayPost),
                            );
                        if (updatedPost != null) {
                          setState(() {
                            _commentCounts[post.id] = updatedPost.comments;
                            // Preserve local like state & count so commenting never overrides/removes like state
                            if (!_likeCounts.containsKey(post.id)) {
                              _likeCounts[post.id] = updatedPost.likes;
                            }
                            if (!_likedStates.containsKey(post.id)) {
                              _likedStates[post.id] = updatedPost.isLiked;
                            }
                          });
                          if (context.mounted) {
                            context.read<ProfileBloc>().add(
                              LoadProfileEvent(
                                isOwnProfile: widget.userId == null,
                              ),
                            );
                          }
                        }
                      },
                      onShare: () async {
                        try {
                          final shareLink =
                              'https://${AppEnvironment.appDomain}/share?type=post&id=${displayPost.id}';
                          final displayPostUserName =
                              displayPost.userName
                                  .trim()
                                  .toLowerCase()
                                  .startsWith('peer ')
                              ? displayPost.userName.trim()
                              : 'Peer ${displayPost.userName.trim()}';
                          final shareText = displayPost.content.isNotEmpty
                              ? '${displayPost.content}\n\n$shareLink'
                              : 'Check out this post from $displayPostUserName:\n$shareLink';
                          await SharePlus.instance.share(
                            ShareParams(
                              text: shareText,
                              subject: 'Post from $displayPostUserName',
                            ),
                          );
                        } catch (e) {
                          debugPrint('Error sharing: $e');
                        }
                      },
                      onReport: () {},
                      onBlock: () {},
                      onDelete: widget.isOwnProfile
                          ? () async {
                              final result = await _postService.deletePost(
                                post.id,
                              );
                              if (result['success'] == true) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Post deleted successfully',
                                      ),
                                    ),
                                  );
                                  context.read<ProfileBloc>().add(
                                    LoadProfileEvent(
                                      isOwnProfile: widget.userId == null,
                                    ),
                                  );
                                  if (widget.isOwnProfile) {
                                    _fetchCreatives();
                                  }
                                }
                              } else {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        result['message'] ??
                                            'Failed to delete post',
                                      ),
                                    ),
                                  );
                                }
                              }
                            }
                          : null,
                      onEdit: widget.isOwnProfile
                          ? () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EditPostScreen(post: post),
                                ),
                              );
                              if (result == true && context.mounted) {
                                context.read<ProfileBloc>().add(
                                  LoadProfileEvent(
                                    isOwnProfile: widget.userId == null,
                                  ),
                                );
                                if (widget.isOwnProfile) {
                                  _fetchCreatives();
                                }
                              }
                            }
                          : null,
                      currentUserId: state.profile.id,
                      currentUserDisplayName: state.profile.fullName,
                    );
                  },
                ),
            ],
            SizedBox(height: _scaleFor(40)),
          ],
        ),
      ),
    );
  }

  void _showShareCardDialog(ProfileEntity profile, int totalConnections) {
    // Log share profile button press
    FirebaseAnalyticsService.logButtonPress(
      buttonId: 'share_profile_button',
      screenName: 'ProfileScreen',
    );

    int p2pMeetings = 0;
    int businessDeals = 0;
    int testimonials = 0;

    final state = context.read<ProfileBloc>().state;
    if (state is ProfileSuccess && state.activitySummary != null) {
      p2pMeetings = state.activitySummary!.activities
          .firstWhere(
            (a) =>
                a.key.toLowerCase().contains('p2p') ||
                a.label.toLowerCase().contains('p2p') ||
                a.key.toLowerCase().contains('meeting') ||
                a.label.toLowerCase().contains('meeting'),
            orElse: () => const ActivityItemEntity(
              key: 'p2p_meetings',
              label: 'P2P Meetings',
              count: 0,
            ),
          )
          .count;

      businessDeals = state.activitySummary!.activities
          .firstWhere(
            (a) =>
                a.key.toLowerCase().contains('business') ||
                a.label.toLowerCase().contains('business') ||
                a.key.toLowerCase().contains('deal') ||
                a.label.toLowerCase().contains('deal') ||
                a.key.toLowerCase().contains('thank') ||
                a.label.toLowerCase().contains('thank'),
            orElse: () => const ActivityItemEntity(
              key: 'business_deals',
              label: 'Business Deals',
              count: 0,
            ),
          )
          .count;

      testimonials = state.activitySummary!.activities
          .firstWhere(
            (a) =>
                a.key.toLowerCase().contains('testimonial') ||
                a.label.toLowerCase().contains('testimonial'),
            orElse: () => const ActivityItemEntity(
              key: 'testimonials',
              label: 'Testimonials',
              count: 0,
            ),
          )
          .count;
    }

    final outerContext = context;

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
            Text(
              'Share Options',
              style: AppTypography.headingLarge.copyWith(
                color: AppColor.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: Icon(Icons.link, color: AppColor.primary, size: 24),
              title: Text(
                'Share Profile Link',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Share the web link to open directly in app',
              ),
              onTap: () {
                Navigator.pop(context);
                final shareUrl =
                    'https://${AppEnvironment.appDomain}/share?type=profile&id=${profile.id}';
                final bool isFem = AppEnvironment.product == Product.fampreneur;
                final displayName = isFem
                    ? profile.fullName.trim()
                    : (profile.fullName.trim().toLowerCase().startsWith('peer ')
                          ? profile.fullName.trim()
                          : 'Peer ${profile.fullName.trim()}');
                final appTitle = isFem
                    ? 'Fempreneur Unity'
                    : (AppEnvironment.product == Product.greenpreneur
                          ? 'Greenpreneur Unity'
                          : 'Peers Global Unity');
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Connect with $displayName on $appTitle!\n\n$shareUrl',
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: Icon(
                Icons.image_outlined,
                color: AppColor.primary,
                size: 24,
              ),
              title: Text(
                'Share Digital ID Card',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Generate and share a digital business card image',
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  outerContext,
                  MaterialPageRoute(
                    builder: (context) => DigitalIdCardScreen(
                      profile: profile,
                      connectionsCount: totalConnections,
                      p2pMeetings: p2pMeetings,
                      businessDeals: businessDeals,
                      testimonials: testimonials,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _onEditProfile(ProfileEntity profile, {int? initialSection}) async {
    // Log edit profile button press
    FirebaseAnalyticsService.logButtonPress(
      buttonId: 'edit_profile_button',
      screenName: 'ProfileScreen',
    );
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: UserProfile.fromEntity(profile),
          initialSection: initialSection,
        ),
      ),
    );
    if (result == true) {
      if (!mounted) return;
      context.read<ProfileBloc>().add(
        const LoadProfileEvent(isOwnProfile: true),
      );
    }
  }

  void _showSubscriptionPlans(BuildContext context) {
    Navigator.of(context).push(
      SubscriptionScreen.route(
        onPurchased: (planCode) async {
          // Reload profile after purchase
          context.read<ProfileBloc>().add(
            const LoadProfileEvent(isOwnProfile: true),
          );
          await AccessControlService.refreshFromServerIfPossible();
        },
      ),
    );
  }
}
