import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/data/repositories_impl/peers_repository_impl.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/domain/usecases/follow_user_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/peers/domain/usecases/get_current_user_id_usecase.dart';
import 'package:unity/features/peers/domain/usecases/get_following_user_ids_usecase.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/geo_nearby/presentation/screens/geo_nearby_screen.dart';
import 'package:unity/screen/chat_screen.dart';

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
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repository = PeersRepositoryImpl(
          connectionService: ConnectionService(),
          peerService: PeerService(),
          apiService: ApiService(),
          storageService: StorageService(),
        );
        return PeersBloc(
          repository: repository,
          getCurrentUserIdUseCase: GetCurrentUserIdUseCase(repository),
          getFollowingUserIdsUseCase: GetFollowingUserIdsUseCase(repository),
          followUserUseCase: FollowUserUseCase(
            ProfileRepositoryImpl(
              remoteDataSource: ProfileRemoteDataSourceImpl(),
            ),
          ),
        )..add(const LoadPeersData());
      },
      child: Builder(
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
                  print(
                    'DEBUG: MyPeersScreen observed state: ${state.runtimeType}',
                  );
                  if (state is PeersLoaded) {
                    print(
                      'DEBUG: MyPeersScreen followedUserIds: ${state.followedUserIds}',
                    );
                  }
                  if (state is PeersLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColor.primary),
                    );
                  }
                  if (state is PeersError) {
                    print(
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
      ),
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
      isTransparent: true,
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
                setState(() {});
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
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Upcoming Feature')));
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
    List<dynamic> items = state.discoverMembers;

    if (query.isNotEmpty) {
      items = items.where((item) {
        // Use the same _getProp logic or similar to extract name for filtering
        final name =
            (_getProp(item, 'displayName') ?? _getProp(item, 'name') ?? '')
                .toString()
                .toLowerCase();
        final company = (_getProp(item, 'companyName') ?? '')
            .toString()
            .toLowerCase();
        final city = (_getProp(item, 'cityName') ?? '')
            .toString()
            .toLowerCase();

        return name.contains(query) ||
            company.contains(query) ||
            city.contains(query);
      }).toList();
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

    final connectedIds = state.connections.map((c) => c.id).toSet();
    final sentRequestIds = state.sentRequests.map((r) => r.memberId).toSet();
    final followedIds = state.followedUserIds;

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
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
          showRank: false,
          action: _buildPeerActions(
            context,
            memberId: memberId,
            isConnected: isConnected,
            isPending: isPending,
            isFollowing: followedIds.contains(memberId),
          ),
          onTap: () {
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
      }, childCount: items.length),
    );
  }

  Widget _buildPeerActions(
    BuildContext context, {
    required String memberId,
    required bool isConnected,
    required bool isPending,
    required bool isFollowing,
  }) {
    if (isConnected) {
      return IconButton(
        icon: const Icon(Iconsax.message5, size: 22),
        color: AppColor.primary,
        tooltip: 'Message',
        constraints: const BoxConstraints(),
        padding: const EdgeInsets.all(6),
        onPressed: () => _openChat(context, memberId),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            isPending ? Iconsax.timer : Icons.handshake_outlined,
            size: 22,
          ),
          color: isPending ? AppColor.textSecondary : AppColor.primary,
          tooltip: isPending ? 'Request Sent' : 'Connect',
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
          onPressed: isPending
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
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: Icon(
            isFollowing ? Iconsax.user_tick : Iconsax.user_add,
            size: 22,
          ),
          color: isFollowing ? Colors.green : AppColor.primaryLight,
          tooltip: isFollowing ? 'Following' : 'Follow',
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
          onPressed: () {
            if (isFollowing) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('You are already following this user'),
                ),
              );
              return;
            }
            context.read<PeersBloc>().add(FollowPeerEvent(memberId));
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Following')));
          },
        ),
      ],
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

  dynamic _getProp(dynamic obj, String propName) {
    try {
      if (obj == null) return null;
      if (propName == 'displayName') {
        try {
          return obj.displayName;
        } catch (_) {
          try {
            return obj.name;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'name') {
        try {
          return obj.name;
        } catch (_) {
          try {
            return obj.displayName;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'companyName') {
        try {
          return obj.companyName;
        } catch (_) {
          try {
            return obj.company;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'cityName') {
        try {
          return obj.cityName;
        } catch (_) {
          try {
            return obj.city;
          } catch (_) {
            try {
              return obj.description;
            } catch (_) {
              return null;
            }
          }
        }
      }
      if (propName == 'id') {
        try {
          return obj.id;
        } catch (_) {
          try {
            return obj.memberId;
          } catch (_) {
            return null;
          }
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
