import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/widgets/shimmer/peer_list_shimmer.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/features/geo_nearby/presentation/screens/geo_nearby_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

enum PeersViewType { discover, connections, requests }

class MyPeersScreen extends StatefulWidget {
  final bool isNestedTab;
  final bool openRequests;
  final bool openConnections;

  /// When provided (by [MainLayoutScreen]), the screen listens to this notifier
  /// and opens the Connections list whenever it fires `true`.
  final ValueNotifier<bool>? openConnectionsNotifier;

  const MyPeersScreen({
    super.key,
    this.isNestedTab = false,
    this.openRequests = false,
    this.openConnections = false,
    this.openConnectionsNotifier,
  });

  @override
  State<MyPeersScreen> createState() => _MyPeersScreenState();
}

class _MyPeersScreenState extends State<MyPeersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSearching = false;

  bool _isShowingConnections = false;
  bool _isShowingRequests = false;

  bool _hasOpenedInitialConnections = false;
  bool _hasOpenedInitialRequests = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // Listen to the notifier injected by MainLayoutScreen.
    // This fires when the user taps Connections from the Profile tab.
    widget.openConnectionsNotifier?.addListener(_onOpenConnectionsNotifier);
  }

  void _onOpenConnectionsNotifier() {
    if (widget.openConnectionsNotifier?.value == true) {
      // Delay one frame so the bloc is ready (the tab may have just become visible).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final state = context.read<PeersBloc>().state;
        if (state is PeersLoaded) {
          _navigateToConnections(context, state);
        }
      });
    }
  }

  Timer? _searchDebounce;
  String _lastSearchQuery = '';
  bool _isSearchingUI = false;

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query == _lastSearchQuery) return;

    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();

    if (query.isEmpty) {
      _lastSearchQuery = '';
      setState(() {
        _isSearchingUI = false;
      });
      context.read<PeersBloc>().add(const SearchPeers(''));
      return;
    }

    // Set UI state to searching immediately
    if (!_isSearchingUI) {
      setState(() {
        _isSearchingUI = true;
      });
    }

    _searchDebounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _lastSearchQuery = query;
      debugPrint(
        '\x1B[33m[DEBUG] MyPeersScreen: Triggering search for "$query"\x1B[0m',
      );
      context.read<PeersBloc>().add(SearchPeers(query));

      // Reset local flag once the event is sent,
      // the Bloc's isSearching will take over from here.
      setState(() {
        _isSearchingUI = false;
      });
    });
  }

  @override
  void dispose() {
    widget.openConnectionsNotifier?.removeListener(_onOpenConnectionsNotifier);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<PeersBloc>().add(LoadMoreDiscoverPeers());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll - 50); // Trigger 50 pixels before bottom
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: _buildAppBar(context),
            body: BlocConsumer<PeersBloc, PeersState>(
              listener: (context, state) {
                if (state is PeersLoaded) {
                  if (widget.openRequests && !_hasOpenedInitialRequests) {
                    _hasOpenedInitialRequests = true;
                    _navigateToRequests(context, state);
                  } else if (widget.openConnections &&
                      !_hasOpenedInitialConnections) {
                    _hasOpenedInitialConnections = true;
                    _navigateToConnections(context, state);
                  }
                }
              },
              builder: (context, state) {
                // debugPrint(
                //   'DEBUG: MyPeersScreen observed state: ${state.runtimeType}',
                // );
                if (state is PeersLoaded) {
                  // debugPrint(
                  //   'DEBUG: MyPeersScreen followedUserIds: ${state.followedUserIds}',
                  // );
                }
                if (state is PeersLoading) {
                  return const SingleChildScrollView(
                    child: Column(
                      children: [
                        SizedBox(height: 16),
                        PeerListShimmer(itemCount: 5),
                      ],
                    ),
                  );
                }
                if (state is PeersError) {
                  // debugPrint(
                  //   'DEBUG: MyPeersScreen observed error: ${state.message}',
                  // );
                  return Center(child: Text('Error: ${state.message}'));
                }
                if (state is PeersLoaded) {
                  return _buildContent(context, state);
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _navigateToRequests(
    BuildContext context,
    PeersLoaded state,
  ) async {
    if (_isShowingRequests) return;
    _isShowingRequests = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (newContext) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: PeersListScreen(
            title: 'Incoming Requests',
            items: state.incomingRequests,
          ),
        ),
      ),
    );
    _isShowingRequests = false;
  }

  Future<void> _navigateToConnections(
    BuildContext context,
    PeersLoaded state,
  ) async {
    if (_isShowingConnections) return;
    _isShowingConnections = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (newContext) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: PeersListScreen(
            title: 'My Connections',
            items: state.connections,
          ),
        ),
      ),
    );
    _isShowingConnections = false;
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return SharedAppBar(
      useRoundedCorners: false,
      automaticallyImplyLeading: false,
      title: _isSearching
          ? Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
                    Iconsax.search_normal_1,
                    color: Colors.grey,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search peers...',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (value) {
                        _onSearchChanged();
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _searchController.clear();
                        context.read<PeersBloc>().add(const SearchPeers(''));
                        _isSearching = false;
                      });
                    },
                    child: const Icon(
                      Icons.close,
                      color: Colors.grey,
                      size: 18,
                    ),
                  ),
                ],
              ),
            )
          : Text('My Peers', style: AppTypography.appBarTitle.copyWith()),
      actions: _isSearching
          ? null
          : [
              IconButton(
                icon: const Icon(
                  Iconsax.search_normal_1,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _isSearching = true;
                  });
                },
              ),
              IconButton(
                icon: const Icon(
                  Iconsax.cup,
                  color: Color(0xFF3B82F6), // Vibrant blue trophy
                  size: 20,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LeaderboardScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(width: 4),
              // User Avatar
              BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, state) {
                  String avatarUrl = '';
                  String name = 'Unity';
                  if (state is ProfileSuccess) {
                    avatarUrl = state.profile.avatar;
                    name = state.profile.fullName;
                  }
                  final resolvedUrl = MediaUrlUtils.resolveMediaUrl(avatarUrl);
                  final hasImage =
                      resolvedUrl.isNotEmpty &&
                      !resolvedUrl.contains('peersuser.png') &&
                      (resolvedUrl.startsWith('http') ||
                          resolvedUrl.startsWith('assets/'));

                  String initials = '?';
                  if (name.isNotEmpty) {
                    final parts = name.trim().split(RegExp(r'\s+'));
                    if (parts.length > 1) {
                      initials = (parts[0][0] + parts[parts.length - 1][0])
                          .toUpperCase();
                    } else {
                      initials = parts[0][0].toUpperCase();
                    }
                  }

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ProfileScreen(isOwnProfile: true),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 16),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        shape: BoxShape.circle,
                        image: hasImage
                            ? DecorationImage(
                                image: resolvedUrl.startsWith('http')
                                    ? NetworkImage(resolvedUrl)
                                    : AssetImage(resolvedUrl) as ImageProvider,
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: !hasImage
                          ? Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: Color(0xFF3B82F6),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ],
    );
  }

  Widget _buildContent(BuildContext context, PeersLoaded state) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickActions(context, state),
                  const SizedBox(height: 8),
                  _buildSectionHeader(),
                ],
              ),
            ),
          ),
          _buildList(state),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, PeersLoaded state) {
    return GridView.count(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 3.4,
      children: [
        _buildActionCard(
          icon: Iconsax.location,
          label: 'Near Me',
          onTap: () async {
            await AccessControlService.refreshFromServerIfPossible();
            if (AccessControlService.isFreePeer) {
              if (context.mounted) {
                await showSubscriptionBottomSheet(context);
              }
              return;
            }
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const GeoNearbyScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Iconsax.profile_2user,
          label: 'Connections',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (newContext) => BlocProvider.value(
                  value: context.read<PeersBloc>(),
                  child: PeersListScreen(
                    title: 'My Connections',
                    items: state.connections,
                  ),
                ),
              ),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.handshake_outlined,
          label: 'Matches',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (newContext) => BlocProvider.value(
                  value: context.read<PeersBloc>(),
                  child: const MatchesScreen(),
                ),
              ),
            );
          },
        ),
        _buildActionCard(
          icon: Iconsax.user_add,
          label: 'Requests',
          badgeCount: state.incomingRequests.length,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (newContext) => BlocProvider.value(
                  value: context.read<PeersBloc>(),
                  child: PeersListScreen(
                    title: 'Incoming Requests',
                    items: state.incomingRequests,
                  ),
                ),
              ),
            );
          },
        ),
        _buildActionCard(
          icon: Iconsax.calendar_1,
          label: 'Events',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const EventsScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    int? badgeCount,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: double
              .infinity, // Crucial: forces card to take full height of GridView cell, preventing compression!
          decoration: BoxDecoration(
            color: AppColor.white,
            borderRadius: BorderRadius.circular(12), // Premium stadium border!
            // boxShadow: [
            //   BoxShadow(
            //     color: Colors.black.withValues(
            //       alpha: 0.025,
            //     ), // Soft premium drop shadow
            //     blurRadius: 10,
            //     offset: const Offset(0, 4),
            //   ),
            // ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: const Color(0xFF3B82F6), // Vibrant blue icons
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF1E293B), // Slate 800
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (badgeCount != null && badgeCount > 0)
          Positioned(
            right: 8,
            top: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(
                  0xFFEF4444,
                ), // Vibrant red notification badge
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'All Peers',
          style: TextStyle(
            fontSize: 20,
            // fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B), // Slate 800
          ),
        ),
        GestureDetector(
          onTap: () {
            setState(() {
              _isSearching = true;
            });
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
            ),
            child: const Center(
              child: Icon(
                Iconsax.search_normal_1,
                color: Color(0xFF3B82F6), // Blue search
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildList(PeersLoaded state) {
    final query = _searchController.text.trim().toLowerCase();
    List<dynamic> items;

    final connectedIds = state.connections.map((c) => c.id).toSet();

    // BUG FIX: Ensure we have a valid current ID by falling back to ProfileBloc
    String? currentId = state.currentUserId;
    if (currentId == null || currentId.isEmpty) {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileSuccess) {
        currentId = profileState.profile.id;
      }
    }

    if (query.isNotEmpty) {
      if (_isSearchingUI || state.isSearching) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: PeerListShimmer(itemCount: 5),
          ),
        );
      }
      // BUG FIX: search results also need the current user filtered out
      items = state.searchResults.where((m) {
        try {
          return m.id != currentId;
        } catch (_) {
          return true;
        }
      }).toList();
    } else {
      // BUG FIX: Always exclude current user even if currentUserId is known from
      // the bloc's already-loaded state. Double-filter UI side for safety.
      final excludedIds = <String?>{
        currentId,
        ...state.connections.map((c) => c.id),
        ...state.incomingRequests.map((r) => r.memberId),
        // Keep sent requests visible in the discover list as requested by the user:
        // ...state.sentRequests.map((r) => r.memberId),
        ...state.blockedUserIds,
      };
      items = state.discoverMembers
          .where((m) => !excludedIds.contains(m.id))
          .toList();
    }

    if (items.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            'No items found',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
        ),
      );
    }

    final sentRequestIds = state.sentRequests.map((r) => r.memberId).toSet();
    final followedIds = state.followedUserIds;

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index >= items.length) {
          return state.isLoadingMore
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColor.primary),
                  ),
                )
              : const SizedBox.shrink();
        }

        final item = items[index];
        String memberId = '';
        if (item is ConnectionModel) {
          memberId = item.id;
        } else if (item is ConnectionRequestModel) {
          memberId = item.memberId;
        } else if (item is SentRequestModel) {
          memberId = item.memberId;
        } else {
          memberId = item.id;
        }

        final isConnected = connectedIds.contains(memberId);
        final isPending = sentRequestIds.contains(memberId);

        return PeerDetailsTile(
          member: item,
          isConnected: isConnected,
          isFollowing: followedIds.contains(memberId),
          connectButtonText: isPending
              ? 'Requested'
              : (isConnected ? 'Message' : 'Connect'),
          onConnectTap: isPending
              ? null
              : () async {
                  await AccessControlService.refreshFromServerIfPossible();
                  if (AccessControlService.isFreePeer) {
                    if (context.mounted) {
                      await showSubscriptionBottomSheet(context);
                    }
                    return;
                  }
                  if (!context.mounted) return;
                  context.read<ProfileBloc>().add(ConnectUserEvent(memberId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Connection request sent')),
                  );
                  context.read<PeersBloc>().add(
                    SyncPeerStatusLocally(
                      memberId: memberId,
                      status: 'pending',
                    ),
                  );
                },
          onMessageTap: isConnected ? () => _openChat(context, memberId) : null,
          onFollowTap: followedIds.contains(memberId)
              ? null
              : () {
                  context.read<PeersBloc>().add(FollowPeerEvent(memberId));
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Following')));
                },
          onTap: () {
            debugPrint(
              '\x1B[33m[DEBUG] MyPeersScreen: Tapped peer with ID: $memberId\x1B[0m',
            );
            final peersBloc = context.read<PeersBloc>();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (routeContext) => MemberProfileScreen(
                  memberId: memberId,
                  initialIsFollowing: followedIds.contains(memberId),
                  onConnectionStatusChanged: () {
                    // Use the captured peersBloc to avoid context issues across routes
                    peersBloc.add(const LoadPeersData(forceRefresh: true));
                  },
                ),
              ),
            );
          },
        );
      }, childCount: items.length + (state.hasMoreDiscover ? 1 : 0)),
    );
  }

  Future<void> _openChat(BuildContext context, String memberId) async {
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(memberId);
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
      }
    }
  }

  // dynamic _getProp(dynamic obj, String propName) {
  //   try {
  //     if (obj == null) return null;
  //     if (propName == 'displayName') {
  //       try {
  //         return obj.displayName;
  //       } catch (_) {
  //         try {
  //           return obj.name;
  //         } catch (_) {
  //           try {
  //             return obj.fullName;
  //           } catch (_) {
  //             return null;
  //           }
  //         }
  //       }
  //     }
  //     if (propName == 'name') {
  //       try {
  //         return obj.name;
  //       } catch (_) {
  //         try {
  //           return obj.displayName;
  //         } catch (_) {
  //           return null;
  //         }
  //       }
  //     }
  //     if (propName == 'companyName') {
  //       try {
  //         return obj.companyName;
  //       } catch (_) {
  //         try {
  //           return obj.company;
  //         } catch (_) {
  //           return null;
  //         }
  //       }
  //     }
  //     if (propName == 'designation') {
  //       try {
  //         return obj.designation;
  //       } catch (_) {
  //         try {
  //           return obj.position;
  //         } catch (_) {
  //           return null;
  //         }
  //       }
  //     }
  //     if (propName == 'cityName') {
  //       try {
  //         return obj.cityName;
  //       } catch (_) {
  //         try {
  //           return obj.city;
  //         } catch (_) {
  //           try {
  //             return obj.description;
  //           } catch (_) {
  //             return null;
  //           }
  //         }
  //       }
  //     }
  //     if (propName == 'id') {
  //       try {
  //         return obj.id;
  //       } catch (_) {
  //         try {
  //           return obj.memberId;
  //         } catch (_) {
  //           return null;
  //         }
  //       }
  //     }
  //     if (propName == 'profileMatch') {
  //       try {
  //         return obj.profileMatch;
  //       } catch (_) {
  //         return null;
  //       }
  //     }
  //     return null;
  //   } catch (e) {
  //     return null;
  //   }
  // }
}
