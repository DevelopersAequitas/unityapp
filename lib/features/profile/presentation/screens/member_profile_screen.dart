import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_header.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

import 'package:unity/features/profile/presentation/widgets/member_profile_influencer_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_about_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_contact_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_experience.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_expertise_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_business_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_testimonials_section.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/screen/edit_post_screen.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart' hide BlockUserEvent;
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';

import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/schedule_meeting_dialog.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/features/profile/presentation/screens/digital_id_card_screen.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/services/profile_service.dart';

class MemberProfileScreen extends StatefulWidget {
  final String memberId;
  final String? displayName;
  final bool? initialIsFollowing;
  final VoidCallback? onConnectionStatusChanged;
  final String? scrollToPostId;

  const MemberProfileScreen({
    super.key,
    required this.memberId,
    this.displayName,
    this.initialIsFollowing,
    this.onConnectionStatusChanged,
    this.scrollToPostId,
  });

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  final GlobalKey _shareKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _postKeys = {};
  bool _hasScrolledToTargetPost = false;
  final bool _isDownloading = false;
  static bool debugLogRedirection = false;

  final Map<String, bool> _likedStates = {};
  final Map<String, int> _likeCounts = {};
  final Map<String, int> _commentCounts = {};

  List<Map<String, dynamic>> _mutualConnections = [];
  bool? _localIsBookmarked;
  bool _isBookmarkProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadMutualConnections();
    _recordProfileView();
  }

  void _recordProfileView() async {
    try {
      await ProfileService().recordProfileView(widget.memberId);
    } catch (_) {}
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToPost(String postId) {
    if (_hasScrolledToTargetPost) return;
    final key = _postKeys[postId];
    if (key != null && key.currentContext != null) {
      _hasScrolledToTargetPost = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Scrollable.ensureVisible(
          key.currentContext!,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      });
    }
  }

  void _loadMutualConnections() async {
    if (!mounted) return;
    try {
      final response = await ConnectionService().getMutualConnections(
        widget.memberId,
      );
      if (response['success'] == true && mounted) {
        final data = response['data'] as Map<String, dynamic>?;
        if (data != null) {
          final conns = data['connections'] as List<dynamic>? ?? [];
          setState(() {
            _mutualConnections = conns.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (_) {}
  }

  void _handleBookmarkToggle(ProfileEntity member) async {
    if (_isBookmarkProcessing) return;

    final peersState = context.read<PeersBloc>().state;
    bool isBookmarkedLocally = false;
    if (peersState is PeersLoaded) {
      isBookmarkedLocally = peersState.bookmarkedPeers.any(
        (m) => m.id == widget.memberId,
      );
    } else {
      isBookmarkedLocally = member.isBookmark;
    }
    final currentBookmarkStatus = _localIsBookmarked ?? isBookmarkedLocally;

    setState(() {
      _localIsBookmarked = !currentBookmarkStatus;
      _isBookmarkProcessing = true;
    });

    try {
      final result = await ConnectionService().toggleBookmark(
        widget.memberId,
        currentBookmarkStatus,
      );

      if (mounted) {
        if (result['success'] == true) {
          final bookmarkedListItem = MemberListItem(
            id: member.id,
            displayName: member.fullName,
            companyName: member.companyName,
            city: member.city,
            profilePhotoUrl: member.avatar,
            designation: member.designation,
            isBookmark: !currentBookmarkStatus,
          );
          context.read<PeersBloc>().add(
            SyncPeerStatusLocally(
              memberId: widget.memberId,
              isBookmarked: !currentBookmarkStatus,
              member: bookmarkedListItem,
            ),
          );

        } else {
          // Revert optimistic update
          setState(() {
            _localIsBookmarked = currentBookmarkStatus;
          });

        }
      }
    } catch (e) {
      if (mounted) {
        // Revert optimistic update
        setState(() {
          _localIsBookmarked = currentBookmarkStatus;
        });

      }
    } finally {
      if (mounted) {
        setState(() {
          _isBookmarkProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => val;

    final peersState = context.read<PeersBloc>().state;
    final bool? isFollowing = (peersState is PeersLoaded)
        ? peersState.followedUserIds.contains(widget.memberId)
        : widget.initialIsFollowing;

    // Retrieve the logged-in user's own profile from the root ProfileBloc
    ProfileEntity? ownProfile;
    try {
      final rootProfileState = context.read<ProfileBloc>().state;
      if (rootProfileState is ProfileSuccess) {
        ownProfile = rootProfileState.profile;
      }
    } catch (_) {}

    final String? currentUserId = (peersState is PeersLoaded)
        ? peersState.currentUserId
        : ownProfile?.id;

    if (currentUserId != null && widget.memberId == currentUserId) {
      if (debugLogRedirection) {
        debugPrint(
          '[MemberProfileScreen] Own profile navigation detected! Redirecting widget.memberId (${widget.memberId}) to own ProfileScreen.',
        );
      }
      return const ProfileScreen(isOwnProfile: true);
    }

    return BlocProvider<ProfileBloc>(
      create: (context) => ProfileBloc.create()
        ..add(
          LoadProfileEvent(
            isOwnProfile: false,
            userId: widget.memberId,
            initialIsFollowing: isFollowing,
          ),
        ),
      child: BlocListener<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileBlockSuccess) {
            AppSnackBar.show(
              context,
              message: state.message,
              type: SnackBarType.success,
            );
            widget.onConnectionStatusChanged?.call();
            Navigator.pop(context);
          }
          if (state is ProfileSuccess) {
            final p = state.profile;
            final visibility =
                p.contactVisibility?.toLowerCase() ?? 'everyone';
            final status =
                p.connectionStatus?.toLowerCase() ?? 'none';
            debugPrint('''
-----------------------------------------------------------
[MemberProfileScreen] Loaded Member Profile (${widget.memberId}):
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
Visibility: $visibility | Connection Status: $status
-----------------------------------------------------------
''');
          }
        },
        child: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            String title = widget.displayName ?? 'Peer Profile';
            List<Widget>? appBarActions;

            if (state is ProfileSuccess) {
              final member = state.profile;
              final cleanName = member.fullName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
              final isBlocked = cleanName.contains('peersglobal');
              if (isBlocked) {
                title = 'Profile Unavailable';
                appBarActions = null;
              } else {
                title = member.fullName;
                appBarActions = [_buildMemberActionMenu(context, member)];
              }
            }

            return Container(
              decoration: BoxDecoration(gradient: AppColor.screenGradient),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                extendBodyBehindAppBar: false,
                appBar: SharedAppBar(
                  titleText: title.toUpperCase(),
                  canShowBack: true,
                  actions: appBarActions,
                  isTransparent: true,
                  useRoundedCorners: false,
                ),
                bottomNavigationBar: _buildStickyActions(
                  context,
                  state,
                  scaleFor,
                ),
                body: Stack(
                  children: [
                    if (state is ProfileSuccess && _isDownloading)
                      Positioned(
                        left: -9999,
                        child: RepaintBoundary(
                          key: _shareKey,
                          child: Padding(
                            padding: const EdgeInsets.all(40.0),
                            child: ProfileShareCard(
                              profile: state.profile,
                              connectionsOverride: state.totalConnections,
                              isSimplified: true,
                            ),
                          ),
                        ),
                      ),
                    _buildBody(context, state, scaleFor, ownProfile),
                    if (_isDownloading)
                      Container(
                        color: Colors.black.withValues(alpha: 0.3),
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProfileState state,
    double Function(double) scaleFor,
    ProfileEntity? ownProfile,
  ) {
    if (state is ProfileLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ProfileError) {
      return ErrorStateView(
        errorMessage: state.message,
        screenName: 'Member Profile',
        onRetry: () => context.read<ProfileBloc>().add(
          LoadProfileEvent(isOwnProfile: false, userId: widget.memberId),
        ),
      );
    }

    if (state is ProfileSuccess) {
      final member = state.profile;
      final cleanName = member.fullName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
      if (cleanName.contains('peersglobal')) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This profile is not accessible.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
        );
      }

      final mediaPosts = state.posts.where((post) {
        final hasImage = post.imageUrl != null && post.imageUrl!.isNotEmpty;
        final hasVideo = post.videoUrl != null && post.videoUrl!.isNotEmpty;
        return hasImage || hasVideo;
      }).toList();

      final peersState = context.read<PeersBloc>().state;
      bool isBookmarkedLocally = false;
      if (peersState is PeersLoaded) {
        isBookmarkedLocally = peersState.bookmarkedPeers.any(
          (m) => m.id == widget.memberId,
        );
      } else {
        isBookmarkedLocally = member.isBookmark;
      }

      if (widget.scrollToPostId != null && widget.scrollToPostId!.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToPost(widget.scrollToPostId!);
        });
      }

      return SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MemberProfileHeader(
              member: member,
              postsCount: member.creativesCount > 0
                  ? member.creativesCount
                  : mediaPosts.length,
              isConnecting: state.isConnecting,
              isActionLoading: state.isActionLoading,
              isBookmarked: _localIsBookmarked ?? isBookmarkedLocally,
              onBookmarkTap: () => _handleBookmarkToggle(member),
              networkConnections: [
                for (final c in _mutualConnections)
                  (
                    name: c['name']?.toString() ?? '',
                    avatarUrl: c['profile_photo']?.toString() ?? '',
                  ),
              ],
              isMutual: true,
              onNetworkRowTap: _mutualConnections.isEmpty
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => BlocProvider.value(
                            value: context.read<PeersBloc>(),
                            child: PeersListScreen(
                              title: 'Mutual Connections',
                              items: _mutualConnections,
                            ),
                          ),
                        ),
                      );
                    },
              onAvatarTap: () {
                if (member.avatar.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FullScreenImageViewer(
                        imageUrl: member.avatar,
                        heroTag: 'profile_${member.id}',
                      ),
                    ),
                  );
                }
              },
              onConnect: () => _handleConnectAction(context),
              onFollow: () => _handleFollowAction(context, member),
              onMessage: () => _handleMessage(context, member),
            ),

            // Influencer / Introduced By Section (if present)
            MemberProfileInfluencerSection(member: member),

            // // Intro Video (if exists)
            //   (member: member, scaleFor: scaleFor),

            // About/Bio Card
            MemberProfileAboutSection(member: member),

            // Contact Card (masked/unmasked connections)
            MemberProfileContactSection(member: member, ownProfile: ownProfile),

            // Professional Experience Row Card
            MemberProfileExperience(member: member),

            // Expertise, Skills & Collaboration Card
            MemberProfileExpertiseSection(member: member),

            // Business Profile Card Grid
            MemberProfileBusinessSection(member: member),

            // Testimonials Section
            ProfileTestimonialsSection(
              userId: member.id.isNotEmpty ? member.id : widget.memberId,
              isOwnProfile: false,
              memberName: member.fullName,
              scaleFor: scaleFor,
            ),

            // Posts Section
            if (mediaPosts.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: scaleFor(16),
                  vertical: scaleFor(6),
                ),
                child: Text(
                  'POSTS',
                  style: TextStyle(
                    fontSize: scaleFor(10.5),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: mediaPosts.length,
                itemBuilder: (context, index) {
                  final post = mediaPosts[index];
                  final isLiked = _likedStates[post.id] ?? post.isLiked;
                  final likesCount = _likeCounts[post.id] ?? post.likes;
                  final commentsCount =
                      _commentCounts[post.id] ?? post.comments;

                  final displayPost = post.copyWith(
                    isLiked: isLiked,
                    likes: likesCount,
                    comments: commentsCount,
                  );

                  final postKey = _postKeys.putIfAbsent(post.id, () => GlobalKey());

                  return KeyedSubtree(
                    key: postKey,
                    child: PostCard(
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
                        ToggleLikeEvent(postId: post.id, isLiked: currentLiked),
                      );
                    },
                    onComment: () async {
                      final updatedPost = await showModalBottomSheet<PostModel>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => CommentBottomSheet(post: displayPost),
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
                      }
                    },
                    onShare: () async {
                      try {
                        final shareLink =
                            'https://${AppEnvironment.appDomain}/share?type=post&id=${displayPost.id}';
                        final displayPostUserName = displayPost.userName.trim().toLowerCase().startsWith('peer ')
                            ? displayPost.userName.trim()
                            : 'Peer ${displayPost.userName.trim()}';
                        final shareText = displayPost.content.isNotEmpty
                            ? '${displayPost.content}\n\n$shareLink'
                            : 'Check out this post from $displayPostUserName:\n$shareLink';
                        await SharePlus.instance.share(
                          ShareParams(text: shareText),
                        );
                      } catch (e) {
                        if (context.mounted) {
                          AppSnackBar.show(
                            context,
                            message: 'Error: $e',
                            type: SnackBarType.error,
                          );
                        }
                      }
                    },
                    onReport: () {},
                    onBlock: () {},
                    onEdit: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditPostScreen(post: post),
                        ),
                      );
                      if (result == true && mounted && context.mounted) {
                        context.read<ProfileBloc>().add(
                          LoadProfileEvent(isOwnProfile: false, userId: widget.memberId),
                        );
                      }
                    },
                    currentUserId: member.id,
                    currentUserDisplayName: member.fullName,
                  ),
                );
              },
            ),
            ],
            SizedBox(height: scaleFor(40)),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildMemberActionMenu(BuildContext context, ProfileEntity member) {
    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';
    final isPending = status == 'pending' || status == 'requested';

    return PopupMenuButton<String>(
      color: AppColor.background,
      icon: const Icon(Icons.more_vert),
      onSelected: (value) => _handleMenuAction(context, value, member),
      itemBuilder: (context) => [
        // Connected State Actions
        if (isConnected) ...[
          if (AppConfigService.instance.isFeatureEnabled('meeting_schedule'))
            PopupMenuItem(
              value: 'schedule',
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 20),
                  const SizedBox(width: 12),
                  Text(AppConfigService.instance.translate('schedule_meeting', 'Schedule Meeting')),
                ],
              ),
            ),
          if (AppConfigService.instance.isFeatureEnabled('collaborations'))
            PopupMenuItem(
              value: 'collaborate_propose',
              child: Row(
                children: [
                  const Icon(Icons.handshake_outlined, size: 20),
                  const SizedBox(width: 12),
                  Text(AppConfigService.instance.translate('propose_collaboration', 'Propose Collaboration')),
                ],
              ),
            ),
        ],

        // Pending State Actions
        if (isPending) ...[
          if (AppConfigService.instance.isFeatureEnabled('meeting_schedule'))
            PopupMenuItem(
              value: 'schedule',
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 20),
                  const SizedBox(width: 12),
                  Text(AppConfigService.instance.translate('schedule_meeting', 'Schedule Meeting')),
                ],
              ),
            ),
        ],

        // Not Connected State Actions
        if (!isConnected && !isPending) ...[
          PopupMenuItem(
            value: 'connect',
            child: Row(
              children: [
                const Icon(Icons.handshake_outlined, size: 20),
                const SizedBox(width: 12),
                Text(AppConfigService.instance.translate('connect_to_collaborate', 'Connect to Collaborate')),
              ],
            ),
          ),
        ],

        if (AppConfigService.instance.isFeatureEnabled('share_profile'))
          PopupMenuItem(
            value: 'share',
            child: Row(
              children: [
                const Icon(Icons.ios_share_outlined, size: 20),
                const SizedBox(width: 12),
                Text(AppConfigService.instance.translate('share_profile', 'Share Profile')),
              ],
            ),
          ),

        const PopupMenuDivider(),

        if (isPending)
          PopupMenuItem(
            value: 'cancel',
            child: Row(
              children: [
                const Icon(Icons.cancel_outlined, size: 20, color: Colors.red),
                const SizedBox(width: 12),
                Text(
                  AppConfigService.instance.translate('withdraw_request', 'Withdraw Request'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ),
          ),

        if (isConnected)
          PopupMenuItem(
            value: 'remove',
            child: Row(
              children: [
                const Icon(Icons.person_remove_outlined, size: 20, color: Colors.red),
                const SizedBox(width: 12),
                Text(
                  AppConfigService.instance.translate('remove_connection', 'Remove Connection'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ),
          ),

        PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              const Icon(Icons.flag_outlined, size: 20, color: Colors.red),
              const SizedBox(width: 12),
              Text(
                AppConfigService.instance.translate('report_profile', 'Report Profile'),
                style: const TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),

        if (AppConfigService.instance.isFeatureEnabled('blocked_users'))
          PopupMenuItem(
            value: 'block',
            child: Row(
              children: [
                const Icon(Icons.block, size: 20, color: Colors.red),
                const SizedBox(width: 12),
                Text(
                  AppConfigService.instance.translate('block_user', 'Block User'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _handleMenuAction(
    BuildContext context,
    String action,
    ProfileEntity member,
  ) {
    switch (action) {
      case 'schedule':
        showDialog(
          context: context,
          builder: (innerContext) => ScheduleMeetingDialog(
            peerId: widget.memberId,
            peerName: member.fullName,
            onMeetingScheduled: () {
              AppSnackBar.show(
                context,
                message: 'Meeting scheduled successfully!',
                type: SnackBarType.success,
              );
            },
          ),
        );
        break;
      case 'block':
        _showConfirmDialog(
          context,
          title: 'Block User',
          content: 'Are you sure you want to block ${member.fullName}?',
          onConfirm: () =>
              context.read<ProfileBloc>().add(BlockUserEvent(widget.memberId)),
          isDestructive: true,
        );
        break;
      case 'remove':
        _showConfirmDialog(
          context,
          title: 'Remove Connection',
          content:
              'Are you sure you want to remove connection with ${member.fullName}?',
          onConfirm: () => context.read<ProfileBloc>().add(
            RemoveConnectionEvent(widget.memberId),
          ),
          isDestructive: true,
        );
        break;
      case 'cancel':
        context.read<ProfileBloc>().add(
          CancelConnectionRequestEvent(widget.memberId),
        );
        break;
      case 'share':
        _showShareCardDialog(member);
        break;
      case 'collaborate_propose':
      case 'connect':
        _handleConnectAction(context);
        break;
      case 'report':
        AppSnackBar.show(
          context,
          message: 'Report submitted successfully!',
          type: SnackBarType.success,
        );
        break;
    }
  }

  void _showShareCardDialog(ProfileEntity profile) {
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
                      connectionsCount: profile.connections,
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

  void _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String content,
    required VoidCallback onConfirm,
    bool isDestructive = false,
  }) {
    showDialog(
      context: context,
      builder: (innerContext) => AlertDialog(
        backgroundColor: AppColor.background,
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(innerContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(innerContext);
              onConfirm();
            },
            style: isDestructive
                ? TextButton.styleFrom(foregroundColor: Colors.red)
                : null,
            child: Text(isDestructive ? title.split(' ')[0] : 'Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleMessage(
    BuildContext context,
    ProfileEntity member,
  ) async {
    try {
      await AccessControlService.refreshFromServerIfPossible();
      if (AccessControlService.isFreePeer &&
          AppConfigService.instance.isFeatureEnabled('subscriptions')) {
        if (context.mounted) {
          await showSubscriptionBottomSheet(context);
        }
        return;
      }
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(widget.memberId);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(widget.memberId);
      }
      // Patch otherUser with known avatar/name if API returned null
      final peerName = member.fullName;
      final peerAvatarUrl = member.avatar.isNotEmpty ? member.avatar : null;
      if (chat.otherUser != null &&
          (chat.otherUser!.profilePhotoUrl == null ||
              chat.otherUser!.profilePhotoUrl!.isEmpty) &&
          (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty)) {
        chat = chat.copyWith(
          otherUser: chat.otherUser!.copyWith(
            profilePhotoUrl: peerAvatarUrl,
            displayName: peerName,
          ),
        );
      } else if (chat.otherUser == null) {
        chat = chat.copyWith(
          otherUser: ChatUser(
            id: widget.memberId,
            displayName: peerName,
            profilePhotoUrl: peerAvatarUrl,
          ),
        );
      }
      if (context.mounted) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)));
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Future<void> _handleConnectAction(BuildContext context) async {
    await AccessControlService.refreshFromServerIfPossible();
    final bool isFree = AccessControlService.isFreePeer;
    if (context.mounted) {
      context.read<ProfileBloc>().add(ConnectUserEvent(widget.memberId));
      widget.onConnectionStatusChanged?.call();
    }
    if (isFree &&
        AppConfigService.instance.isFeatureEnabled('subscriptions') &&
        context.mounted) {
      Navigator.of(context).push(SubscriptionScreen.route());
    }
  }

  Future<void> _handleFollowAction(
    BuildContext context,
    ProfileEntity member,
  ) async {
    final nextFollowStatus = !member.isFollowing;
    debugPrint(
      'DEBUG: _handleFollowAction called. member.isFollowing = ${member.isFollowing}, nextFollowStatus = $nextFollowStatus',
    );
    final bloc = context.read<ProfileBloc>();
    debugPrint(
      'DEBUG: _handleFollowAction resolving ProfileBloc: ${bloc.hashCode}',
    );
    bloc.add(ToggleFollowEvent(widget.memberId));
    context.read<PeersBloc>().add(
      SyncPeerStatusLocally(
        memberId: widget.memberId,
        isFollowing: nextFollowStatus,
      ),
    );
    AppSnackBar.show(
      context,
      message: nextFollowStatus
          ? 'Following ${member.fullName}'
          : 'Unfollowed ${member.fullName}',
      type: SnackBarType.info,
    );
  }

  Widget _buildStickyActions(
    BuildContext context,
    ProfileState state,
    double Function(double) scaleFor,
  ) {
    if (state is! ProfileSuccess) return const SizedBox.shrink();
    final member = state.profile;
    final cleanName = member.fullName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (cleanName.contains('peersglobal')) {
      return const SizedBox.shrink();
    }
    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';
    final showChat = AppConfigService.instance.isFeatureEnabled('chat_messaging');
    final showSchedule = AppConfigService.instance.isFeatureEnabled('meeting_schedule');

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(10),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: AppColor.borderLight)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Primary Action Button (Connect, Message, or Request Sent)
                Expanded(
                  child: _buildPrimaryStickyButton(
                    context,
                    state,
                    member,
                    status,
                    scaleFor,
                  ),
                ),
                SizedBox(width: scaleFor(9)),
                // Secondary action: Schedule Meeting if connected, "Say Hi" if not connected
                if (isConnected) ...[
                  if (showSchedule) ...[
                    _buildSecondaryIconButton(context, member, status, scaleFor),
                    SizedBox(width: scaleFor(9)),
                  ],
                ] else if (showChat) ...[
                  Expanded(
                    child: _actionButton(
                      label: 'Say Hi',
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => _handleMessage(context, member),
                      scaleFor: scaleFor,
                      isPrimary: false,
                      borderColor: AppColor.borderLight,
                    ),
                  ),
                  SizedBox(width: scaleFor(9)),
                ],
                // Follow/Following icon button
                _buildFollowIconButton(context, state, member, scaleFor),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryStickyButton(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    String status,
    double Function(double) scaleFor,
  ) {
    final isConnected = status == 'connected';
    final isPending = status == 'pending' || status == 'requested';
    final showChat = AppConfigService.instance.isFeatureEnabled('chat_messaging');

    if (isConnected) {
      if (showChat) {
        return _actionButton(
          label: 'Message',
          icon: Icons.chat_bubble,
          onTap: () => _handleMessage(context, member),
          scaleFor: scaleFor,
          isPrimary: true,
        );
      }
      return _actionButton(
        label: 'Connected',
        icon: Icons.check_circle,
        onTap: null,
        scaleFor: scaleFor,
        isPrimary: false,
        backgroundColor: AppColor.successLight,
        textColor: AppColor.success,
        borderColor: AppColor.success.withValues(alpha: 0.3),
      );
    } else if (isPending) {
      return _actionButton(
        label: 'Request Sent',
        icon: Icons.schedule,
        onTap: null,
        scaleFor: scaleFor,
        isPrimary: false,
        backgroundColor: Colors.amber.shade600,
        textColor: Colors.white,
        borderColor: Colors.amber.shade700,
      );
    } else {
      return _actionButton(
        label: 'Connect',
        icon: Icons.handshake,
        onTap: () => _handleConnectAction(context),
        scaleFor: scaleFor,
        isPrimary: true,
        isLoading: state.isConnecting,
      );
    }
  }

  Widget _buildSecondaryIconButton(
    BuildContext context,
    ProfileEntity member,
    String status,
    double Function(double) scaleFor,
  ) {
    return Container(
      width: scaleFor(46),
      height: scaleFor(46),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColor.borderLight, width: 1.5),
      ),
      child: IconButton(
        icon: Icon(
          Icons.calendar_month_outlined,
          color: AppColor.primary,
          size: scaleFor(22),
        ),
        tooltip: 'Schedule Meeting',
        onPressed: () {
          showDialog(
            context: context,
            builder: (innerContext) => ScheduleMeetingDialog(
              peerId: widget.memberId,
              peerName: member.fullName,
              onMeetingScheduled: () {
                AppSnackBar.show(
                  context,
                  message: 'Meeting scheduled successfully!',
                  type: SnackBarType.success,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildFollowIconButton(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    double Function(double) scaleFor,
  ) {
    final isFollowing = member.isFollowing;
    final color = AppColor.primary;

    return GestureDetector(
      onTap: () => _handleFollowAction(context, member),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isFollowing ? color.withValues(alpha: 0.10) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isFollowing)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(Icons.add, size: 14, color: color),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(Icons.check, size: 14, color: color),
              ),
            Text(
              isFollowing ? 'Following' : 'Follow',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required double Function(double) scaleFor,
    bool isPrimary = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
    double? width,
  }) {
    return SizedBox(
      height: scaleFor(46),
      width: width,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: isLoading
            ? const SizedBox.shrink()
            : Icon(icon, size: scaleFor(20)),
        label: isLoading
            ? SizedBox(
                height: scaleFor(20),
                width: scaleFor(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    textColor ?? (isPrimary ? Colors.white : AppColor.primary),
                  ),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(14.5),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              backgroundColor ?? (isPrimary ? AppColor.primary : Colors.white),
          foregroundColor:
              textColor ?? (isPrimary ? Colors.white : AppColor.primary),
          elevation: isPrimary ? 2 : 0,
          padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(scaleFor(100)),
            side: borderColor != null
                ? BorderSide(color: borderColor)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
