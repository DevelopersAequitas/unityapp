import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/app_navigation_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../bloc/peers_bloc.dart';
import '../bloc/peers_event.dart';
import '../bloc/peers_state.dart';
import '../widgets/peer_card.dart';
import '../../../p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import '../widgets/peers_invite_header_card.dart';
import '../widgets/peers_skeleton_loader.dart';
import 'connections_screen.dart';
import 'matches_screen.dart';
import 'near_me_screen.dart';
import 'package:geolocator/geolocator.dart';
import '../bloc/near_me_bloc.dart';
import '../bloc/near_me_event.dart';
import 'peer_requests_screen.dart';
import '../../../../core/widgets/sub_tab_strip.dart';

class MyPeersScreen extends StatefulWidget {
  final int initialTabIndex;
  final String? initialSearchQuery;

  /// True when shown as a tab inside Home: no own app bar (Home's app bar
  /// and search are used) and no own Scaffold.
  final bool embedded;
  const MyPeersScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialSearchQuery,
    this.embedded = false,
  });

  @override
  State<MyPeersScreen> createState() => _MyPeersScreenState();
}

class _MyPeersScreenState extends State<MyPeersScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  late int _activeTab;
  late final PageController _pageController;
  // Matches (card swipes) and Near Me (map drags) use horizontal gestures
  // themselves, so page swiping is off while one of them is the settled tab.
  bool _swipeLocked = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    var start = widget.initialTabIndex;
    if (widget.embedded) {
      // Another screen asked for a sub tab before this tab was built.
      start = PeersSubTabRequest.pending.value ?? start;
      PeersSubTabRequest.pending.value = null;
      PeersSubTabRequest.pending.addListener(_onSubTabRequested);
    }
    _activeTab = start.clamp(0, 4);
    _pageController = PageController(initialPage: _activeTab);
    _swipeLocked = _locksSwipe(_activeTab);
    _scrollController.addListener(_onScroll);
    final bloc = context.read<PeersBloc>();
    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery!.trim().isNotEmpty) {
      _isSearching = true;
      _searchController.text = widget.initialSearchQuery!;
      bloc.add(PeersSearchChanged(widget.initialSearchQuery!));
    } else if (bloc.state.searchQuery.isNotEmpty) {
      bloc.add(const PeersSearchChanged(''));
    } else if (bloc.state.status == PeersStatus.initial ||
        bloc.state.status == PeersStatus.failure ||
        bloc.state.peers.isEmpty) {
      bloc.add(const PeersFetchRequested());
    } else {
      bloc.add(const PeersRefreshRequested());
    }
    if (_activeTab == 4) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNearMeSelection();
      });
    }
  }

  static bool _locksSwipe(int tab) => tab == 3 || tab == 4;

  /// A request to open one sub tab while this tab is already built.
  void _onSubTabRequested() {
    final tab = PeersSubTabRequest.pending.value;
    if (tab == null) return;
    PeersSubTabRequest.pending.value = null;
    _onTabSelected(tab.clamp(0, 4));
  }

  void _selectTab(int index) {
    if (index == _activeTab) return;
    setState(() => _activeTab = index);
    if (index == 4) {
      _handleNearMeSelection();
    }
  }

  /// Tab tapped in the strip: slide to neighbours, jump further away so the
  /// tabs in between aren't built (and don't fetch) on the way.
  void _onTabSelected(int index) {
    final from = _activeTab;
    _selectTab(index);
    if (!_pageController.hasClients) return;
    if ((index - from).abs() == 1) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _pageController.jumpToPage(index);
    }
  }

  bool _onPageScrollEnd(ScrollEndNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.horizontal) return false;
    final lock = _locksSwipe(_activeTab);
    if (lock != _swipeLocked) setState(() => _swipeLocked = lock);
    return false;
  }

  Future<void> _handleNearMeSelection() async {
    final bloc = context.read<NearMeBloc>();
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          AppSnackBar.showInfo(
            context,
            'Please enable GPS location services to find nearby peers.',
          );
        }
        bloc.add(const NearMeFetchRequested(refresh: true));
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever && mounted) {
        AppSnackBar.showError(
          context,
          'Location permission is permanently denied. Please enable it in app settings.',
        );
      }
    } catch (_) {
      // Fallback
    }
    if (mounted) {
      bloc.add(const NearMeFetchRequested(refresh: true));
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _pageController.dispose();
    _searchController.dispose();
    PeersSubTabRequest.pending.removeListener(_onSubTabRequested);
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= (maxScroll - 300)) {
      final peersBloc = context.read<PeersBloc>();
      if (!peersBloc.state.isLoadingMore && peersBloc.state.hasMore) {
        peersBloc.add(const PeersLoadMoreRequested());
      }
    }
  }

  void _onSearchClose() {
    _searchDebounce?.cancel();
    setState(() {
      _isSearching = false;
      _searchController.clear();
    });
    context.read<PeersBloc>().add(const PeersSearchChanged(''));
  }

  String get _currentTitle {
    switch (_activeTab) {
      case 1:
        return 'Connections';
      case 2:
        return 'Requests';
      case 3:
        return 'Matches';
      case 4:
        return 'Nearby Peers';
      default:
        return 'All Peers';
    }
  }

  static const List<SubTabItem> _tabs = [
    SubTabItem(
      value: 0,
      label: 'All',
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
    ),
    SubTabItem(value: 1, label: 'Connections', icon: Icons.link_rounded),
    SubTabItem(
      value: 2,
      label: 'Requests',
      icon: Icons.person_add_outlined,
      activeIcon: Icons.person_add_rounded,
    ),
    SubTabItem(
      value: 3,
      label: 'Matches',
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
    ),
    SubTabItem(
      value: 4,
      label: 'Near Me',
      icon: Icons.location_on_outlined,
      activeIcon: Icons.location_on_rounded,
    ),
  ];

  Widget _buildBody() {
    return ResponsiveContainer(
      child: Column(
        children: [
          SubTabStrip(
            items: _tabs,
            selected: _activeTab,
            onSelected: _onTabSelected,
          ),
          Expanded(
            child: NotificationListener<ScrollEndNotification>(
              onNotification: _onPageScrollEnd,
              child: PageView(
                controller: _pageController,
                physics: _swipeLocked
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                onPageChanged: _selectTab,
                children: [
                  KeepAlivePage(child: _buildAllPeersTab()),
                  const KeepAlivePage(child: ConnectionsScreen(isTab: true)),
                  const KeepAlivePage(child: PeerRequestsScreen(isTab: true)),
                  KeepAlivePage(
                    child: MatchesScreen(
                      isTab: true,
                      hasHomeBottomNav: widget.embedded,
                    ),
                  ),
                  const KeepAlivePage(child: NearMeScreen(isTab: true)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();
    return AppGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        appBar: AppCommonBar(
          title: _currentTitle,
          showBack: Navigator.canPop(context),
          showSearch: _activeTab == 0,
          showChat: true,
          showNotifications: true,
          showProfile: true,
          isSearching: _isSearching,
          searchController: _searchController,
          searchHint: 'Search peers by name, company, city...',
          onSearchTap: () => setState(() => _isSearching = true),
          onSearchClose: _onSearchClose,
          onSearchChanged: (query) {
            _searchDebounce?.cancel();
            if (query.trim().isEmpty) {
              context.read<PeersBloc>().add(const PeersSearchChanged(''));
              return;
            }
            _searchDebounce = Timer(const Duration(milliseconds: 250), () {
              if (!mounted) return;
              context.read<PeersBloc>().add(PeersSearchChanged(query));
            });
          },
          onNotificationsTap: () {
            Navigator.of(context).pushNamed(AppRoutes.notifications);
          },
          onProfileTap: () {
            Navigator.of(context).pushNamed(AppRoutes.profile);
          },
          onBackTap: () => Navigator.of(context).pop(),
        ),
        body: _buildBody(),
      ),
    );
  }

  void _checkAndFillViewport(PeersState state) {
    if (_activeTab != 0 ||
        state.status != PeersStatus.success ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _activeTab != 0 || !_scrollController.hasClients) return;
      final peersBloc = context.read<PeersBloc>();
      if (peersBloc.state.status != PeersStatus.success ||
          !peersBloc.state.hasMore ||
          peersBloc.state.isLoadingMore) {
        return;
      }
      if (_scrollController.position.extentAfter < 300) {
        peersBloc.add(const PeersLoadMoreRequested());
      }
    });
  }

  Widget _buildAllPeersTab() {
    return BlocBuilder<PeersBloc, PeersState>(
      builder: (context, state) {
        _checkAndFillViewport(state);
        return RefreshIndicator(
          color: AppColor.primaryBlue,
          onRefresh: () async {
            context.read<PeersBloc>().add(const PeersRefreshRequested());
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Scrolls away with the list so peers get the full screen.
              const SliverToBoxAdapter(child: PeersInviteHeaderCard()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 0, bottom: 4),
                  // child: PeersSectionHeader(
                  //   selectedSort: state.selectedSort,
                  //   onSortTap: () {
                  //     PeersSortBottomSheet.show(
                  //       context,
                  //       selectedSort: state.selectedSort,
                  //       onSortSelected: (sort) {
                  //         context.read<PeersBloc>().add(PeersSortChanged(sort));
                  //       },
                  //     );
                  //   },
                  // ),
                ),
              ),
              if ((state.status == PeersStatus.loading ||
                      state.isLoadingMore) &&
                  state.peers.isEmpty)
                const SliverToBoxAdapter(child: PeersSkeletonLoader())
              else if (state.status == PeersStatus.failure &&
                  state.peers.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppErrorView(
                    title: 'Unable to Load Peers',
                    message: state.errorMessage,
                    onRetry: () => context.read<PeersBloc>().add(
                      const PeersRefreshRequested(),
                    ),
                    screenName: 'Peers Directory',
                  ),
                )
              else if (state.peers.isEmpty)
                SliverToBoxAdapter(child: _buildEmptyState(state.searchQuery))
              else
                SliverList.builder(
                  itemCount: state.peers.length + (state.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == state.peers.length) {
                      if (state.isLoadingMore) {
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
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: TextButton(
                            onPressed: () => context.read<PeersBloc>().add(
                              const PeersLoadMoreRequested(),
                            ),
                            child: const Text(
                              'Load more peers',
                              style: TextStyle(
                                color: AppColor.primaryBlue,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    final peer = state.peers[index];
                    final statusLower = peer.connectionStatus.toLowerCase();
                    final isConnected =
                        statusLower == 'connected' ||
                        statusLower == 'approved' ||
                        statusLower == 'accepted';

                    return RepaintBoundary(
                      child: PeerCard(
                        key: ValueKey(
                          '${peer.id}_${peer.isFollowing}_${peer.isBookmarked}_${peer.connectionStatus}',
                        ),
                        peer: peer,
                        onConnect: () {
                          context.read<PeersBloc>().add(
                            PeerConnectRequested(peer.id),
                          );
                        },
                        onFollow: () {
                          context.read<PeersBloc>().add(
                            PeerFollowToggled(
                              peerId: peer.id,
                              isCurrentlyFollowing: peer.isFollowing,
                            ),
                          );
                        },
                        onScheduleP2P: isConnected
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
                        onBookmark: () {
                          context.read<PeersBloc>().add(
                            PeerBookmarkToggled(
                              peerId: peer.id,
                              isCurrentlyBookmarked: peer.isBookmarked,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 80 + MediaQuery.of(context).padding.bottom,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String query) {
    final isSearching = query.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            isSearching
                ? Icons.search_off_rounded
                : Icons.people_outline_rounded,
            size: 48,
            color: AppColor.lightTextDisabled,
          ),
          const SizedBox(height: 12),
          Text(
            isSearching ? 'No peers found for "$query"' : 'No peers found',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColor.lightTextPrimary,
            ),
          ),
          if (isSearching) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                context.read<PeersBloc>().add(const PeersSearchChanged(''));
              },
              child: const Text('Clear search'),
            ),
          ],
        ],
      ),
    );
  }
}
