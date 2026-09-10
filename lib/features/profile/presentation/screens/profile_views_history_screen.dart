import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/features/profile/domain/usecases/get_profile_views_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_views/profile_views_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_views/profile_views_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_views/profile_views_state.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/widgets/profile_views/profile_views_empty_state.dart';
import 'package:unity/features/profile/presentation/widgets/profile_views/profile_views_filter_chips.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class ProfileViewsHistoryScreen extends StatelessWidget {
  const ProfileViewsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final remoteDataSource = ProfileRemoteDataSourceImpl();
    final repository = ProfileRepositoryImpl(remoteDataSource: remoteDataSource);
    final useCase = GetProfileViewsUseCase(repository);

    return BlocProvider(
      create: (_) => ProfileViewsBloc(getProfileViewsUseCase: useCase)
        ..add(const LoadProfileViewsEvent()),
      child: const _ProfileViewsHistoryView(),
    );
  }
}

class _ProfileViewsHistoryView extends StatefulWidget {
  const _ProfileViewsHistoryView();

  @override
  State<_ProfileViewsHistoryView> createState() => _ProfileViewsHistoryViewState();
}

class _ProfileViewsHistoryViewState extends State<_ProfileViewsHistoryView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSearching = false;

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
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final state = context.read<ProfileViewsBloc>().state;
      if (state is ProfileViewsLoaded && state.hasMore && !state.isLoadingMore) {
        context.read<ProfileViewsBloc>().add(const LoadMoreProfileViewsEvent());
      }
    }
  }

  void _onPeerTap(BuildContext context, ProfileViewerEntity viewer, String? currentUserId) {
    if (currentUserId != null && viewer.id == currentUserId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ProfileScreen(isOwnProfile: true),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MemberProfileScreen(
          memberId: viewer.id,
          onConnectionStatusChanged: () {
            try {
              context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
            } catch (_) {}
          },
        ),
      ),
    );
  }

  Future<void> _onConnectTap(BuildContext context, ProfileViewerEntity viewer) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) {
        await showSubscriptionBottomSheet(context);
      }
      return;
    }
    if (!context.mounted) return;
    try {
      context.read<ProfileBloc>().add(ConnectUserEvent(viewer.id));
    } catch (_) {}
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Connection request sent')),
    );
    try {
      context.read<PeersBloc>().add(
        SyncPeerStatusLocally(
          memberId: viewer.id,
          status: 'pending',
        ),
      );
    } catch (_) {}
  }

  void _onFollowTap(BuildContext context, ProfileViewerEntity viewer, bool isFollowing) {
    try {
      if (isFollowing) {
        context.read<PeersBloc>().add(UnfollowPeerEvent(viewer.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unfollowed')),
        );
      } else {
        context.read<PeersBloc>().add(FollowPeerEvent(viewer.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Following')),
        );
      }
    } catch (_) {}
  }

  Future<void> _onMessageTap(BuildContext context, ProfileViewerEntity viewer) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) {
        await showSubscriptionBottomSheet(context);
      }
      return;
    }
    final chatService = ChatService();
    try {
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(viewer.id);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(viewer.id);
      }
      if (chat.otherUser != null &&
          (chat.otherUser!.profilePhotoUrl == null ||
              chat.otherUser!.profilePhotoUrl!.isEmpty) &&
          (viewer.profileImageUrl != null && viewer.profileImageUrl!.isNotEmpty)) {
        chat = chat.copyWith(
          otherUser: chat.otherUser!.copyWith(
            profilePhotoUrl: viewer.profileImageUrl,
            displayName: viewer.name.isNotEmpty ? viewer.name : chat.otherUser!.displayName,
          ),
        );
      } else if (chat.otherUser == null && viewer.name.isNotEmpty) {
        chat = chat.copyWith(
          otherUser: ChatUser(
            id: viewer.id,
            displayName: viewer.name,
            profilePhotoUrl: viewer.profileImageUrl,
          ),
        );
      }
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Widget _buildAppBarTitle(BuildContext context) {
    if (_isSearching) {
      return Container(
        height: 38.0,
        decoration: BoxDecoration(
          color: AppColor.cardBackground,
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(color: AppColor.borderLight),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: Row(
          children: [
            Icon(
              Iconsax.search_normal_1,
              color: AppColor.textSecondary,
              size: 16.0,
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: AppConfigService.instance.translate(
                    'search_viewers_hint',
                    'Search viewers...',
                  ),
                  hintStyle: AppTypography.bodySmall.copyWith(
                    color: AppColor.textTertiary,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8.0),
                ),
                onChanged: (val) {
                  context
                      .read<ProfileViewsBloc>()
                      .add(FilterProfileViewsEvent(searchQuery: val));
                },
              ),
            ),
            GestureDetector(
              onTap: () {
                _searchController.clear();
                context
                    .read<ProfileViewsBloc>()
                    .add(const FilterProfileViewsEvent(searchQuery: ''));
                setState(() {
                  _isSearching = false;
                });
              },
              child: Icon(
                Icons.close,
                color: AppColor.textSecondary,
                size: 18.0,
              ),
            ),
          ],
        ),
      );
    }

    final title = AppConfigService.instance.translate(
      'profile_views_title',
      'Who Viewed My Profile',
    );
    return Text(
      title,
      style: AppTypography.appBarTitle.withColor(AppColor.textPrimary),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.cardBackground,
      appBar: SharedAppBar(
        title: _buildAppBarTitle(context),
        isTransparent: true,
        actions: _isSearching
            ? null
            : [
                IconButton(
                  icon: Icon(
                    Iconsax.search_normal_1,
                    color: AppColor.textSecondary,
                    size: 20.0,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSearching = true;
                    });
                  },
                ),
              ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context
              .read<ProfileViewsBloc>()
              .add(const LoadProfileViewsEvent(isRefresh: true));
        },
        color: AppColor.primary,
        child: BlocBuilder<ProfileViewsBloc, ProfileViewsState>(
          builder: (context, viewsState) {
            if (viewsState is ProfileViewsLoading || viewsState is ProfileViewsInitial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (viewsState is ProfileViewsError) {
              return ErrorStateView(
                message: viewsState.message,
                onRetry: () {
                  context
                      .read<ProfileViewsBloc>()
                      .add(const LoadProfileViewsEvent());
                },
              );
            }

            if (viewsState is ProfileViewsLoaded) {
              final isFiltering = viewsState.searchQuery.isNotEmpty ||
                  viewsState.selectedFilter.toLowerCase() != 'all';

              // Retrieve connection/follow context from PeersBloc and ProfileBloc
              PeersState? peersState;
              try {
                peersState = context.watch<PeersBloc>().state;
              } catch (_) {}

              final connectedIds = (peersState is PeersLoaded)
                  ? peersState.connections.map((c) => c.id).toSet()
                  : <String>{};
              final sentIds = (peersState is PeersLoaded)
                  ? peersState.sentRequests.map((r) => r.memberId).toSet()
                  : <String>{};
              final followedIds = (peersState is PeersLoaded)
                  ? peersState.followedUserIds
                  : <String>{};

              String? currentUserId = (peersState is PeersLoaded) ? peersState.currentUserId : null;
              if (currentUserId == null) {
                try {
                  final profState = context.watch<ProfileBloc>().state;
                  if (profState is ProfileSuccess) {
                    currentUserId = profState.profile.id;
                  }
                } catch (_) {}
              }

              return ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ProfileViewsFilterChips(
                      selectedFilter: viewsState.selectedFilter,
                      allCount: viewsState.allCount,
                      todayCount: viewsState.todayCount,
                      thisWeekCount: viewsState.thisWeekCount,
                      onFilterSelected: (val) {
                        context
                            .read<ProfileViewsBloc>()
                            .add(FilterProfileViewsEvent(filter: val));
                      },
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  if (viewsState.filteredViews.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                      child: ProfileViewsEmptyState(isSearching: isFiltering),
                    )
                  else
                    ...viewsState.filteredViews.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final viewer = item.viewer;
                      final isConnected = connectedIds.contains(viewer.id);
                      final isPending = sentIds.contains(viewer.id);
                      final isFollowing = followedIds.contains(viewer.id);

                      return Column(
                        children: [
                          PeerDetailsTile(
                            member: viewer,
                            isConnected: isConnected,
                            isFollowing: isFollowing,
                            connectButtonText: isPending ? 'Requested' : null,
                            onTap: () => _onPeerTap(context, viewer, currentUserId),
                            onConnectTap: isPending
                                ? null
                                : () => _onConnectTap(context, viewer),
                            onFollowTap: () =>
                                _onFollowTap(context, viewer, isFollowing),
                            onMessageTap: () => _onMessageTap(context, viewer),
                          ),
                          if (index < viewsState.filteredViews.length - 1)
                            const Divider(
                              height: 1,
                              color: Color(0xFFF1F5F9),
                              indent: 76,
                            ),
                        ],
                      );
                    }),
                  if (viewsState.isLoadingMore)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: AppColor.primary,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
