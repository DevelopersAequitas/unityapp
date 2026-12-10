import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../peers/domain/usecases/follow_user_usecase.dart';
import '../../../peers/domain/usecases/send_connection_request_usecase.dart';
import '../../../peers/domain/usecases/toggle_peer_bookmark_usecase.dart';
import '../../../peers/domain/usecases/unfollow_user_usecase.dart';
import '../../../p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import '../../../peers/presentation/widgets/peer_card.dart';
import '../../../peers/presentation/widgets/peers_skeleton_loader.dart';
import '../../domain/usecases/get_profile_views_usecase.dart';
import '../bloc/profile_views_bloc.dart';
import '../bloc/profile_views_event.dart';
import '../bloc/profile_views_state.dart';
import '../widgets/who_viewed_empty_view.dart';

class WhoViewedMyProfileScreen extends StatelessWidget {
  final String? highlightPeerId;

  const WhoViewedMyProfileScreen({super.key, this.highlightPeerId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => ProfileViewsBloc(
        getProfileViewsUseCase: ctx.read<GetProfileViewsUseCase>(),
        followUserUseCase: ctx.read<FollowUserUseCase>(),
        unfollowUserUseCase: ctx.read<UnfollowUserUseCase>(),
        togglePeerBookmarkUseCase: ctx.read<TogglePeerBookmarkUseCase>(),
        sendConnectionRequestUseCase: ctx.read<SendConnectionRequestUseCase>(),
      )..add(const ProfileViewsFetchRequested()),
      child: _WhoViewedMyProfileView(highlightPeerId: highlightPeerId),
    );
  }
}

class _WhoViewedMyProfileView extends StatefulWidget {
  final String? highlightPeerId;

  const _WhoViewedMyProfileView({this.highlightPeerId});

  @override
  State<_WhoViewedMyProfileView> createState() =>
      _WhoViewedMyProfileViewState();
}

class _WhoViewedMyProfileViewState extends State<_WhoViewedMyProfileView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _hasScrolledToHighlight = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= (maxScroll - 300)) {
      context.read<ProfileViewsBloc>().add(
        const ProfileViewsLoadMoreRequested(),
      );
    }
  }

  void _onSearchClose() {
    setState(() {
      _isSearching = false;
      _searchController.clear();
    });
    context.read<ProfileViewsBloc>().add(const ProfileViewsSearchChanged(''));
  }

  String _formatViewedAt(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inDays >= 30) {
      final months = (diff.inDays / 30).floor();
      return months == 1 ? '1 month ago' : '$months months ago';
    } else if (diff.inDays >= 7) {
      final weeks = (diff.inDays / 7).floor();
      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    } else if (diff.inDays >= 1) {
      return diff.inDays == 1 ? 'Yesterday' : '${diff.inDays} days ago';
    } else if (diff.inHours >= 1) {
      return diff.inHours == 1 ? '1 hour ago' : '${diff.inHours} hours ago';
    } else if (diff.inMinutes >= 1) {
      return diff.inMinutes == 1 ? '1 min ago' : '${diff.inMinutes} mins ago';
    } else {
      return 'Just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileViewsBloc, ProfileViewsState>(
      listenWhen: (prev, curr) =>
          (curr.errorMessage != null &&
              curr.status != ProfileViewsStatus.failure &&
              prev.errorMessage != curr.errorMessage) ||
          (widget.highlightPeerId != null &&
              !_hasScrolledToHighlight &&
              curr.status == ProfileViewsStatus.success &&
              curr.views.isNotEmpty),
      listener: (context, state) {
        if (state.errorMessage != null) {
          AppSnackBar.showError(context, state.errorMessage!);
        }

        if (widget.highlightPeerId != null &&
            !_hasScrolledToHighlight &&
            state.status == ProfileViewsStatus.success &&
            state.views.isNotEmpty) {
          final targetIndex = state.filteredViews.indexWhere(
            (v) =>
                v.viewer.id == widget.highlightPeerId ||
                v.id == widget.highlightPeerId,
          );
          if (targetIndex != -1) {
            _hasScrolledToHighlight = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Future.delayed(const Duration(milliseconds: 250), () {
                if (!_scrollController.hasClients || !mounted) return;
                final targetOffset = (targetIndex * 148.0).clamp(
                  0.0,
                  _scrollController.position.maxScrollExtent,
                );
                _scrollController.animateTo(
                  targetOffset,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              });
            });
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppCommonBar(
          showBack: true,
          title: 'Who Viewed Your Profile',
          showSearch: true,
          isSearching: _isSearching,
          searchController: _searchController,
          searchHint: 'Search profile visitors...',
          onSearchTap: () => setState(() => _isSearching = true),
          onSearchClose: _onSearchClose,
          onSearchChanged: (query) {
            context.read<ProfileViewsBloc>().add(
              ProfileViewsSearchChanged(query),
            );
          },
          onBackTap: () => Navigator.of(context).pop(),
        ),
        body: AppGradientBackground(
          child: ResponsiveContainer(
            child: BlocBuilder<ProfileViewsBloc, ProfileViewsState>(
              builder: (context, state) {
                if (state.status == ProfileViewsStatus.loading &&
                    state.views.isEmpty) {
                  return const PeersSkeletonLoader();
                }

                if (state.status == ProfileViewsStatus.failure &&
                    state.views.isEmpty) {
                  return AppErrorView(
                    message:
                        state.errorMessage ?? 'Failed to load profile views',
                    onRetry: () {
                      context.read<ProfileViewsBloc>().add(
                        const ProfileViewsFetchRequested(refresh: true),
                      );
                    },
                  );
                }

                if (state.isLocked) {
                  return _LockedViewersNotice(totalViews: state.totalViews);
                }

                final views = state.filteredViews;

                if (views.isEmpty) {
                  return RefreshIndicator(
                    color: AppColor.primaryBlue,
                    onRefresh: () async {
                      context.read<ProfileViewsBloc>().add(
                        const ProfileViewsFetchRequested(refresh: true),
                      );
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: WhoViewedEmptyView(
                            isSearch: state.searchQuery.isNotEmpty,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColor.primaryBlue,
                  onRefresh: () async {
                    context.read<ProfileViewsBloc>().add(
                      const ProfileViewsFetchRequested(refresh: true),
                    );
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 8, bottom: 24),
                    itemCount: views.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 0),
                    itemBuilder: (context, index) {
                      if (index == views.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColor.primaryBlue,
                            ),
                          ),
                        );
                      }

                      final viewItem = views[index];
                      final peer = viewItem.viewer;
                      final isHighlighted =
                          widget.highlightPeerId != null &&
                          (viewItem.id == widget.highlightPeerId ||
                              peer.id == widget.highlightPeerId);
                      final timeAgo = _formatViewedAt(viewItem.viewedAt);

                      return RepaintBoundary(
                        child: PeerCard(
                          key: ValueKey(
                            '${peer.id}_${peer.isFollowing}_${peer.isBookmarked}_${peer.connectionStatus}_$isHighlighted',
                          ),
                          peer: peer,
                          isHighlighted: isHighlighted,
                          timeAgo: timeAgo,
                          onConnect: () {
                            context.read<ProfileViewsBloc>().add(
                              ProfileViewsSendConnectionRequested(peer.id),
                            );
                          },
                          onFollow: () {
                            context.read<ProfileViewsBloc>().add(
                              ProfileViewsToggleFollowRequested(
                                peerId: peer.id,
                                isCurrentlyFollowing: peer.isFollowing,
                              ),
                            );
                          },
                          onBookmark: () {
                            context.read<ProfileViewsBloc>().add(
                              ProfileViewsToggleBookmarkRequested(
                                peerId: peer.id,
                                isCurrentlyBookmarked: peer.isBookmarked,
                              ),
                            );
                          },
                          onScheduleP2P: peer.isConnected
                              ? () {
                                  ScheduleP2pMeetingSheet.show(
                                    context,
                                    initialPeer: peer,
                                    onSuccess: () {
                                      AppSnackBar.showSuccess(
                                        context,
                                        'Meeting invitation sent successfully',
                                      );
                                    },
                                  );
                                }
                              : null,
                          onMessage: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.directChat,
                              arguments: {
                                'peer_id': peer.id,
                                'peer_name': peer.displayName,
                                'peer_avatar': peer.profilePhotoUrl,
                              },
                            );
                          },
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.peerProfile,
                              arguments: peer.id,
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Free plan: names are hidden by the server. Text and CTA come from the
/// activity-limits config, never hardcoded limits.
class _LockedViewersNotice extends StatelessWidget {
  const _LockedViewersNotice({required this.totalViews});

  final int totalViews;

  @override
  Widget build(BuildContext context) {
    final upgrade = ActivityLimitsService.instance
        .limitFor('profile_views.names')
        ?.upgrade;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 40),
            const SizedBox(height: 12),
            Text(
              '$totalViews Peers viewed your profile',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (upgrade != null && upgrade.message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(upgrade.message, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.membershipPaywall,
                arguments: {if (upgrade != null) 'upgrade': upgrade.toMap()},
              ),
              child: Text(
                (upgrade?.cta.isNotEmpty ?? false)
                    ? upgrade!.cta
                    : 'View Membership',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
