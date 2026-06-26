import 'package:flutter/material.dart';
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
import 'package:unity/features/profile/presentation/widgets/profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/profile_completion_banner.dart';
import 'package:unity/features/profile/presentation/widgets/profile_posts_grid.dart';
import 'package:unity/features/profile/presentation/widgets/profile_creatives_grid.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/features/profile/presentation/widgets/profile_extensive_info.dart';
import 'package:unity/features/profile/presentation/widgets/profile_shimmer.dart';
import 'package:unity/features/profile/presentation/widgets/profile_referral_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_membership_row.dart';
import 'package:unity/features/profile/presentation/widgets/profile_connection_buttons.dart';
import 'package:unity/features/profile/presentation/widgets/profile_circles_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_social_links_section.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/followers_list_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/post_detail/presentation/screens/post_detail_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/profile_model.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:ui' as ui;
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/widgets/profile_modern_share_card.dart';
import 'package:file_saver/file_saver.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';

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

class _ProfileEditSection {
  final String title;
  final String subtitle;
  final IconData icon;
  final int completion;
  final int index;

  const _ProfileEditSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.completion,
    required this.index,
  });
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  static const double _kHorizontalPadding = 20.0;
  final GlobalKey _shareKey = GlobalKey();

  int _selectedTemplateIndex = 0; // 0: Professional, 1: Modern
  bool _isDownloading = false;
  bool _isExiting = false;
  final bool _isNavigatingAway = false;

  int _selectedProfileTab = 0; // 0: Posts, 1: Creatives
  List<dynamic> _creatives = [];
  bool _isLoadingCreatives = false;
  String? _creativesError;
  final PostService _postService = PostService();

  double _scaleFor(double val) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 600) return val * 1.25;
    if (w >= 400) return val;
    return val * 0.85;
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
        if (widget.isOwnProfile && currentState is ProfileSuccess) {
          isIncomplete = !currentState.profile.isComplete;
        }

        return PopScope(
          canPop: !isIncomplete || _isNavigatingAway,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (_isExiting || _isNavigatingAway) return;

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              if (!mounted) return;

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
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text(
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
                _isExiting = true;
                Navigator.pop(context);
              } else if (shouldExit == false) {
                // User clicked "Complete Profile"
                if (currentState is ProfileSuccess) {
                  _onEditProfile(currentState.profile);
                }
              }
            });
          },
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFDDE4FF), // Light indigo
                  Color(0xFFFFF1F1), // Light rose
                ],
              ),
            ),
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
                  if (widget.isOwnProfile)
                    BlocBuilder<ProfileBloc, ProfileState>(
                      builder: (context, profileState) {
                        return IconButton(
                          tooltip: "Activities Summary",
                          icon: const Icon(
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
                  if (widget.isOwnProfile)
                    BlocBuilder<HomeBloc, HomeState>(
                      builder: (context, homeState) {
                        final count = homeState.meetingRequestsCount;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            IconButton(
                              tooltip: "Menu",
                              icon: const Icon(
                                Iconsax.menu_1,
                                color: AppColor.textPrimary,
                                size: 24,
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const MenuScreen(),
                                ),
                              ),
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
                        // Hidden share card for image generation
                        Positioned(
                          left: -9999, // Off-screen
                          child: RepaintBoundary(
                            key: _shareKey,
                            child: Padding(
                              padding: const EdgeInsets.all(
                                40.0,
                              ), // Prevent shadow cutoff
                              child: _selectedTemplateIndex == 0
                                  ? ProfileShareCard(
                                      profile: state.profile,
                                      connectionsOverride:
                                          state.totalConnections,
                                    )
                                  : ProfileModernShareCard(
                                      profile: state.profile,
                                      connectionsOverride:
                                          state.totalConnections,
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

                  return const Center(child: Text('Something went wrong'));
                },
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
                  coverUrl: profile.coverPhotoId,
                  userId: profile.id,
                  avatarUrl: profile.avatar,
                  fullName: profile.fullName,
                  designation: profile.designation,
                  companyName: profile.companyName,
                  completionPercentage: profile.completionPercentage,
                  medalRank: profile.medalRank,
                  posts: mediaPosts.length,
                  connections: state.totalConnections,
                  followers: state.totalFollowers,
                  badges: profile.badges,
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
                  location: profile.location,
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
                )
                .animate()
                .fade(duration: 500.ms)
                .slideY(begin: 0.2, end: 0, duration: 500.ms),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _kHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    [
                          // ProfileInfoSection(
                          //   profile: profile,
                          //   scaleFor: _scaleFor,
                          // ),
                          // SizedBox(height: _scaleFor(16)),
                          if (widget.isOwnProfile &&
                              profile.completionPercentage < 100) ...[
                            SizedBox(height: _scaleFor(16)),
                            ProfileCompletionBanner(
                              completionPercentage:
                                  profile.completionPercentage,
                              scaleFor: _scaleFor,
                              onCompletePressed: () => _onEditProfile(profile),
                            ),
                          ],
                          if (widget.isOwnProfile) ...[
                            SizedBox(height: _scaleFor(16)),
                            ProfileReferralSection(
                              referralCode:
                                  state.referralCode ?? profile.referralCode,
                              scaleFor: _scaleFor,
                            ),
                            SizedBox(height: _scaleFor(16)),
                            _buildProfileSectionsCard(profile),
                          ],
                          SizedBox(height: _scaleFor(16)),
                          ProfileMembershipRow(
                            profile: profile,
                            scaleFor: _scaleFor,
                            onRenewPressed: widget.isOwnProfile
                                ? () => _showSubscriptionPlans(context)
                                : null,
                          ),
                          if (profile.joinedCircles.isNotEmpty) ...[
                            SizedBox(height: _scaleFor(16)),
                            ProfileCirclesSection(
                              circles: profile.joinedCircles,
                              scaleFor: _scaleFor,
                            ),
                          ],
                          SizedBox(height: _scaleFor(16)),
                          ProfileExtensiveInfo(
                            profile: profile,
                            scaleFor: _scaleFor,
                          ),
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
                          if (widget.isOwnProfile) ...[
                            SizedBox(height: _scaleFor(24)),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  width: 1.5,
                                ),
                                // boxShadow: [
                                //   BoxShadow(
                                //     color: Colors.black.withValues(alpha: 0.05),
                                //     blurRadius: 10,
                                //     offset: const Offset(0, 4),
                                //   ),
                                // ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedProfileTab = 0;
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _selectedProfileTab == 0
                                              ? Colors.white
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          boxShadow: _selectedProfileTab == 0
                                              ? [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.1),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Posts (${mediaPosts.length})',
                                          style: TextStyle(
                                            color: _selectedProfileTab == 0
                                                ? AppColor.textHeading
                                                : AppColor.textSecondary,
                                            fontWeight: _selectedProfileTab == 0
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            fontSize: _scaleFor(14),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedProfileTab = 1;
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _selectedProfileTab == 1
                                              ? Colors.white
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          boxShadow: _selectedProfileTab == 1
                                              ? [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.1),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Creatives (${_creatives.length})',
                                          style: TextStyle(
                                            color: _selectedProfileTab == 1
                                                ? AppColor.textHeading
                                                : AppColor.textSecondary,
                                            fontWeight: _selectedProfileTab == 1
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            fontSize: _scaleFor(14),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: _scaleFor(16)),
                            if (_selectedProfileTab == 0) ...[
                              ProfilePostsGrid(
                                posts: mediaPosts,
                                isLoading: state.isLoadingPosts,
                                scaleFor: _scaleFor,
                                onPostTap: (post) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PostDetailScreen(
                                        post: post,
                                        currentUserId: state.profile.id,
                                        currentUserDisplayName:
                                            state.profile.fullName,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ] else ...[
                              if (_creativesError != null)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    vertical: _scaleFor(24),
                                  ),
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
                                )
                              else
                                ProfileCreativesGrid(
                                  creatives: _creatives,
                                  isLoading: _isLoadingCreatives,
                                  scaleFor: _scaleFor,
                                ),
                            ],
                          ] else ...[
                            Text(
                              'Posts',
                              style: TextStyle(
                                fontSize: _scaleFor(18),
                                fontWeight: FontWeight.w800,
                                color: AppColor.textHeading,
                              ),
                            ),
                            SizedBox(height: _scaleFor(16)),
                            ProfilePostsGrid(
                              posts: mediaPosts,
                              isLoading: state.isLoadingPosts,
                              scaleFor: _scaleFor,
                              onPostTap: (post) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PostDetailScreen(
                                      post: post,
                                      currentUserId: state.profile.id,
                                      currentUserDisplayName:
                                          state.profile.fullName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                          SizedBox(height: _scaleFor(40)),
                        ]
                        .animate(interval: 50.ms)
                        .fade(duration: 500.ms)
                        .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSectionsCard(ProfileEntity profile) {
    final sections = [
      _ProfileEditSection(
        title: 'My Identity',
        subtitle: 'Photo, name, about, city and experience',
        icon: Iconsax.user_edit,
        completion: _personalCompletionPercentage(profile),
        index: 0,
      ),
      _ProfileEditSection(
        title: 'My Business',
        subtitle: 'Company details, services and collaboration goals',
        icon: Iconsax.briefcase,
        completion: _businessCompletionPercentage(profile),
        index: 1,
      ),
      _ProfileEditSection(
        title: 'My Preferences',
        subtitle: 'Skills, interests and industries',
        icon: Iconsax.diamonds,
        completion: _interestsCompletionPercentage(profile),
        index: 2,
      ),
      _ProfileEditSection(
        title: 'Privacy & Social',
        subtitle: 'Visibility and social links',
        icon: Iconsax.eye_slash,
        completion: _privacyCompletionPercentage(profile),
        index: 3,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_scaleFor(14)),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              _scaleFor(16),
              _scaleFor(14),
              _scaleFor(16),
              _scaleFor(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Profile Sections',
                    style: TextStyle(
                      color: AppColor.textHeading,
                      fontSize: _scaleFor(16),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${profile.completionPercentage}% complete',
                  style: TextStyle(
                    color: AppColor.buttonbackgroundcolor,
                    fontSize: _scaleFor(12),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < sections.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColor.borderLight,
              ),
            _buildProfileSectionRow(profile, sections[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileSectionRow(
    ProfileEntity profile,
    _ProfileEditSection section,
  ) {
    final isComplete = section.completion >= 100;

    return InkWell(
      onTap: () => _onEditProfile(profile, initialSection: section.index),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _scaleFor(14),
          vertical: _scaleFor(12),
        ),
        child: Row(
          children: [
            Container(
              width: _scaleFor(38),
              height: _scaleFor(38),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(_scaleFor(10)),
              ),
              child: Icon(
                section.icon,
                size: _scaleFor(19),
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            SizedBox(width: _scaleFor(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          section.title,
                          style: TextStyle(
                            color: AppColor.textHeading,
                            fontSize: _scaleFor(14),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _buildSectionCompletionBadge(section.completion),
                    ],
                  ),
                  SizedBox(height: _scaleFor(4)),
                  Text(
                    section.subtitle,
                    style: TextStyle(
                      color: AppColor.textSecondary,
                      fontSize: _scaleFor(11),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: _scaleFor(10)),
            Text(
              isComplete ? 'Edit' : 'Complete',
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontSize: _scaleFor(12),
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(width: _scaleFor(4)),
            Icon(
              Iconsax.arrow_right_3,
              size: _scaleFor(16),
              color: AppColor.buttonbackgroundcolor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCompletionBadge(int completion) {
    final isComplete = completion >= 100;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _scaleFor(7),
        vertical: _scaleFor(3),
      ),
      decoration: BoxDecoration(
        color: isComplete
            ? Colors.green.withValues(alpha: 0.1)
            : AppColor.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(_scaleFor(999)),
      ),
      child: Text(
        isComplete ? 'Done' : '$completion%',
        style: TextStyle(
          color: isComplete ? Colors.green.shade700 : AppColor.primary,
          fontSize: _scaleFor(10),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  int _personalCompletionPercentage(ProfileEntity profile) {
    int completed = 0;
    const total = 9;
    if (profile.firstName?.isNotEmpty ?? false) completed++;
    if (profile.lastName?.isNotEmpty ?? false) completed++;
    if (profile.companyName?.isNotEmpty ?? false) completed++;
    if (profile.designation?.isNotEmpty ?? false) completed++;
    if (profile.about?.isNotEmpty ?? false) completed++;
    if (profile.gender != null) completed++;
    if (profile.dob != null) completed++;
    if (profile.experienceYears != null) completed++;
    if (profile.experienceSummary?.isNotEmpty ?? false) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _businessCompletionPercentage(ProfileEntity profile) {
    int completed = 0;
    const total = 5;
    if (profile.businessType?.isNotEmpty ?? false) completed++;
    if (profile.yearOfEstablishment != null) completed++;
    if (profile.annualRevenueRange?.isNotEmpty ?? false) completed++;
    if (profile.superpower?.isNotEmpty ?? false) completed++;
    if (profile.productsServicesOffered?.isNotEmpty ?? false) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _interestsCompletionPercentage(ProfileEntity profile) {
    return (profile.skills.isNotEmpty || profile.interests.isNotEmpty)
        ? 100
        : 0;
  }

  int _privacyCompletionPercentage(ProfileEntity profile) {
    return profile.contactVisibility != null ? 100 : 0;
  }

  void _showShareCardDialog(ProfileEntity profile, int totalConnections) {
    // Log share profile button press
    FirebaseAnalyticsService.logButtonPress(
      buttonId: 'share_profile_button',
      screenName: 'ProfileScreen',
    );
    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Template Selector
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTemplateTab(
                          label: 'Professional',
                          isSelected: _selectedTemplateIndex == 0,
                          onTap: () {
                            setState(() => _selectedTemplateIndex = 0);
                            setDialogState(() {});
                          },
                        ),
                        _buildTemplateTab(
                          label: 'Modern',
                          isSelected: _selectedTemplateIndex == 1,
                          onTap: () {
                            setState(() => _selectedTemplateIndex = 1);
                            setDialogState(() {});
                          },
                        ),
                      ],
                    ),
                  ),

                  Flexible(
                    child: SingleChildScrollView(
                      child: _selectedTemplateIndex == 0
                          ? ProfileShareCard(
                              profile: profile,
                              connectionsOverride: totalConnections,
                            )
                          : ProfileModernShareCard(
                              profile: profile,
                              connectionsOverride: totalConnections,
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _saveProfilePdfToDevice(profile);
                        },
                        icon: const Icon(Iconsax.document_download, size: 20),
                        label: const Text('Save PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _shareProfilePdf(profile);
                        },
                        icon: const Icon(Iconsax.share, size: 20),
                        label: const Text('Share'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTemplateTab({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColor.buttonbackgroundcolor : Colors.white70,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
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
          profile: UserProfile(
            id: profile.id,
            fullName: profile.fullName,
            username: profile.username,
            bio: profile.bio,
            avatar: profile.avatar,
            location: profile.location,
            posts: profile.posts,
            connections: profile.connections,
            badges: profile.badges,
            firstName: profile.firstName,
            lastName: profile.lastName,
            companyName: profile.companyName,
            designation: profile.designation,
            businessType: profile.businessType,
            about: profile.about,
            gender: profile.gender,
            dob: profile.dob,
            experienceYears: profile.experienceYears,
            experienceSummary: profile.experienceSummary,
            city: profile.city,
            state: profile.state,
            country: profile.country,
            preferredLanguage: profile.preferredLanguage,
            businessLogoId: profile.businessLogoId,
            businessCategoryId: profile.businessCategoryId,
            businessSubCategory: profile.businessSubCategory,
            companyType: profile.companyType,
            yearOfEstablishment: profile.yearOfEstablishment,
            annualRevenueRange: profile.annualRevenueRange,
            numberOfEmployees: profile.numberOfEmployees,
            gstNumber: profile.gstNumber,
            businessWebsite: profile.businessWebsite,
            superpower: profile.superpower,
            iCanHelpWith: profile.iCanHelpWith,
            iAmLookingFor: profile.iAmLookingFor,
            businessKeywords: profile.businessKeywords,
            productsServicesOffered: profile.productsServicesOffered,
            secondaryMobile: profile.secondaryMobile,
            linkedinProfile: profile.linkedinProfile,
            instagramHandle: profile.instagramHandle,
            twitterHandle: profile.twitterHandle,
            facebookProfile: profile.facebookProfile,
            youtubeChannel: profile.youtubeChannel,
            otherWebsite: profile.otherWebsite,
            contactVisibility: profile.contactVisibility,
            businessAddress: profile.businessAddress,
            businessCity: profile.businessCity,
            businessState: profile.businessState,
            businessPincode: profile.businessPincode,
            businessCountry: profile.businessCountry,
            googleMapsLatitude: profile.googleMapsLatitude,
            googleMapsLongitude: profile.googleMapsLongitude,
            industriesOfInterest: profile.industriesOfInterest,
            collaborationGoals: profile.collaborationGoals,
            preferredMeetingFormat: profile.preferredMeetingFormat,
            willingToMentor: profile.willingToMentor,
            openToCrossCityCollaboration: profile.openToCrossCityCollaboration,
            openToSpeakingAtEvents: profile.openToSpeakingAtEvents,
            skills: profile.skills,
            interests: profile.interests,
            socialLinks: profile.socialLinks != null
                ? SocialLinks(
                    linkedin: profile.socialLinks!.linkedin,
                    facebook: profile.socialLinks!.facebook,
                    instagram: profile.socialLinks!.instagram,
                    website: profile.socialLinks!.website,
                  )
                : null,
            profilePhotoId: profile.profilePhotoId,
            coverPhotoId: profile.coverPhotoId,
          ),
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
    showSubscriptionBottomSheet(
      context,
      onPurchased: (planCode) async {
        // Reload profile after purchase
        context.read<ProfileBloc>().add(
          const LoadProfileEvent(isOwnProfile: true),
        );
        await AccessControlService.refreshFromServerIfPossible();
      },
    );
  }

  Future<Uint8List> _generatePdfBytes() async {
    // Delay to ensure the off-screen widget is rendered
    await Future.delayed(const Duration(milliseconds: 600));

    final boundary =
        _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('Could not find share card boundary');
    }

    // Convert boundary to image with high pixel ratio for quality
    final image = await boundary.toImage(pixelRatio: 3.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('Could not generate image data');
    }

    final buffer = byteData.buffer.asUint8List();

    // Create a PDF document and add the image to it
    final pdf = pw.Document();
    final pdfImage = pw.MemoryImage(buffer);

    // Make the PDF page exactly the size of the high-res image
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(imageWidth, imageHeight),
        margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain));
        },
      ),
    );

    return await pdf.save();
  }

  Future<void> _saveProfilePdfToDevice(ProfileEntity profile) async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final pdfBytes = await _generatePdfBytes();

      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';

      // Use file_saver to correctly interact with MediaStore/Downloads on Android 10+
      // saveAs() opens the system file picker so the user can save exactly where they want (e.g. Downloads)
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: pdfBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF downloaded successfully!'),
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving PDF: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  Future<void> _shareProfilePdf(ProfileEntity profile) async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final pdfBytes = await _generatePdfBytes();

      // Get temporary directory for sharing
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = await File('${tempDir.path}/$fileName').create();

      // Write bytes to file
      await file.writeAsBytes(pdfBytes);

      // Share the file
      await SharePlus.instance.share(
        ShareParams(
          text: 'Connect with ${profile.fullName} on Peers Global Unity!',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }
}
