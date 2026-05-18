import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/geo_nearby/presentation/screens/geo_nearby_screen.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';

import 'package:unity/widgets/shimmer/peer_list_shimmer.dart';

enum PeersViewType { discover, connections, requests }

class MyPeersScreen extends StatefulWidget {
  final bool isNestedTab;
  final bool openRequests;
  final bool openConnections;
  const MyPeersScreen({
    super.key,
    this.isNestedTab = false,
    this.openRequests = false,
    this.openConnections = false,
  });

  @override
  State<MyPeersScreen> createState() => _MyPeersScreenState();
}

class _MyPeersScreenState extends State<MyPeersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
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
                  if (widget.openRequests) {
                    _navigateToRequests(context, state);
                  } else if (widget.openConnections) {
                    _navigateToConnections(context, state);
                  }
                }
              },
              builder: (context, state) {
                debugPrint(
                  'DEBUG: MyPeersScreen observed state: ${state.runtimeType}',
                );
                if (state is PeersLoaded) {
                  debugPrint(
                    'DEBUG: MyPeersScreen followedUserIds: ${state.followedUserIds}',
                  );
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
                  debugPrint(
                    'DEBUG: MyPeersScreen observed error: ${state.message}',
                  );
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

  void _navigateToRequests(BuildContext context, PeersLoaded state) {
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
  }

  void _navigateToConnections(BuildContext context, PeersLoaded state) {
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
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return SharedAppBar(
      // isTransparent: true,
      useRoundedCorners: false,
      title: _isSearching
          ? TextField(
              controller: _searchController,
              autofocus: true,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Search...',
                border: InputBorder.none,
              ),
              onChanged: (value) {
                _onSearchChanged();
              },
            )
          : null,
      titleText: _isSearching ? null : 'My Peers',
      actions: [
        IconButton(
          icon: Icon(
            _isSearching ? Iconsax.close_circle : Iconsax.search_normal_1,
            color: AppColor.textPrimary,
          ),
          onPressed: () {
            setState(() {
              if (_isSearching) {
                _searchController.clear();
                _isSearching = false;
              } else {
                _isSearching = true;
              }
            });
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
                  const SizedBox(height: 12),
                  _buildSectionHeader(),
                  // const SizedBox(height: 12),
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
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 3.4,
      children: [
        _buildActionCard(
          icon: Iconsax.location5,
          label: 'Near Me',
          color: const Color(0xFF6366F1),
          isSelected: false,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const GeoNearbyScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.person_add,
          label: 'Connects',
          color: const Color(0xFF3B82F6),
          isSelected: false,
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
          icon: Icons.people,
          label: 'Matches',
          color: const Color(0xFF8B5CF6),
          isSelected: false,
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
        // if (state.incomingRequests.isNotEmpty)
        _buildActionCard(
          icon: Iconsax.document5,
          label: 'Requests',
          color: const Color(0xFF64748B),
          isSelected: false,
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
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
    int? badgeCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isSelected ? color : Colors.white,
        borderRadius: BorderRadius.circular(8),
        // boxShadow: [
        //   BoxShadow(
        //     color: color.withOpacity(0.1),
        //     blurRadius: 10,
        //     offset: const Offset(0, 4),
        //   ),
        // ],
        border: isSelected ? null : Border.all(color: Colors.white, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              children: [
                Icon(icon, color: isSelected ? Colors.white : color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isSelected ? Colors.white : AppColor.textPrimary,
                    ),
                  ),
                ),
                if (badgeCount != null && badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'All Peers',
          style: AppTypography.h3.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColor.textHeading,
          ),
        ),
      ],
    );
  }

  Widget _buildList(PeersLoaded state) {
    final query = _searchController.text.trim().toLowerCase();
    List<dynamic> items;

    final connectedIds = state.connections.map((c) => c.id).toSet();

    if (query.isNotEmpty) {
      if (_isSearchingUI || state.isSearching) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: PeerListShimmer(itemCount: 5),
          ),
        );
      }
      items = state.searchResults;
    } else {
      // Filter out all "interacted" peers from the discovery list
      final excludedIds = {
        if (state.currentUserId != null) state.currentUserId,
        ...state.connections.map((c) => c.id),
        ...state.incomingRequests.map((r) => r.memberId),
        ...state.sentRequests.map((r) => r.memberId),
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
              ? 'Pending'
              : (isConnected ? 'Message' : 'Connect'),
          onConnectTap: isPending
              ? null
              : () {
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
