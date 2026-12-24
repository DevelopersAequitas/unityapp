import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/widgets/app_common_bar.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/common_peer_selector_sheet.dart';

import '../../../circles/domain/entities/circle_entity.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_event.dart';
import '../../../circles/presentation/bloc/circles_state.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../bloc/chat_list/chat_list_bloc.dart';
import '../bloc/chat_list/chat_list_event.dart';
import '../bloc/chat_list/chat_list_state.dart';
import '../widgets/chat_empty_view.dart';
import '../widgets/chat_hub_circle_tile.dart';
import '../widgets/chat_hub_conversation_tile.dart';
import '../widgets/chat_shimmer_loading.dart';

class ChatHubScreen extends StatefulWidget {
  const ChatHubScreen({super.key});

  @override
  State<ChatHubScreen> createState() => _ChatHubScreenState();
}

class _ChatHubScreenState extends State<ChatHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _isSearching = false;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _currentTabIndex = _tabController.index);
      }
    });
    context.read<ChatListBloc>().add(const LoadChatListEvent());
    context.read<CirclesBloc>().add(const CirclesFetchRequested());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _startNewChat() async {
    if (!PaywallGateHelper.checkPro(
      context,
      message: 'Upgrade to Pro to start direct messages.',
    )) {
      return;
    }
    final peer = await CommonPeerSelectorSheet.show(
      context,
      title: 'Start Direct Chat',
      requirePro: !ActivityLimitsService.instance.canChooseFreePeers(
        'chat',
      ),
    );
    if (!mounted || peer == null) return;
    await Navigator.pushNamed(
      context,
      AppRoutes.directChat,
      arguments: {
        'peer_id': peer.id,
        'peer_name': peer.displayName,
        'peer_avatar': peer.profilePhotoUrl,
      },
    );
    if (mounted) {
      context.read<ChatListBloc>().add(const RefreshChatListEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F172A)
          : const Color(0xFFF8FAFC),
      appBar: AppCommonBar(
        title: 'Messages',
        showBack: !_isSearching,
        showSearch: true,
        isSearching: _isSearching,
        searchController: _searchController,
        searchHint: 'Search conversations or peers...',
        onSearchTap: () => setState(() => _isSearching = true),
        onSearchChanged: (val) {
          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 250), () {
            if (mounted) {
              context.read<ChatListBloc>().add(SearchChatsEvent(val));
            }
          });
        },
        onSearchClose: () {
          _searchDebounce?.cancel();
          _searchController.clear();
          context.read<ChatListBloc>().add(const SearchChatsEvent(''));
          setState(() => _isSearching = false);
        },
        showChat: false,
        onBackTap: () => Navigator.pop(context),
      ),
      body: Column(
        children: [
          _buildFloatingCapsuleTabBar(isDark),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildDirectTab(context), _buildCirclesTab(context)],
            ),
          ),
        ],
      ),
      floatingActionButton: _currentTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _startNewChat,
              backgroundColor: AppColor.primaryBlue,
              elevation: 4,
              icon: const Icon(
                Icons.edit_square,
                color: Colors.white,
                size: 18,
              ),
              label: const Text(
                'New Chat',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildFloatingCapsuleTabBar(bool isDark) {
    return BlocSelector<ChatListBloc, ChatListState, int>(
      selector: (state) => state.totalUnreadCount,
      builder: (context, unreadCount) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1E293B).withValues(alpha: 0.9)
                : const Color(0xFFEEF2F6),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.05),
              width: 1,
            ),
          ),
          child: TabBar(
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            indicator: BoxDecoration(
              color: isDark ? AppColor.primaryBlue : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? AppColor.primaryBlue.withValues(alpha: 0.35)
                      : Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            labelColor: isDark ? Colors.white : AppColor.primaryBlue,
            unselectedLabelColor: isDark
                ? AppColor.darkTextSecondary
                : AppColor.lightTextSecondary,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 16),
                    const SizedBox(width: 6),
                    const Text('Direct'),
                    if (unreadCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primaryPink,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.groups_outlined, size: 17),
                    SizedBox(width: 6),
                    Text('Circles'),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDirectTab(BuildContext context) {
    return BlocBuilder<ChatListBloc, ChatListState>(
      builder: (context, state) {
        if (state.status == ChatListStatus.loading) {
          return const ChatShimmerLoading();
        }
        if (state.status == ChatListStatus.error &&
            state.filteredDirectChats.isEmpty) {
          return AppErrorView(
            title: 'Unable to Load Messages',
            message: state.errorMessage,
            onRetry: () =>
                context.read<ChatListBloc>().add(const LoadChatListEvent()),
            screenName: 'Messages',
          );
        }
        if (state.filteredDirectChats.isEmpty) {
          final isSearching = state.searchQuery.isNotEmpty;
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSearching
                        ? Icons.search_off_rounded
                        : Icons.chat_bubble_outline_rounded,
                    size: 48,
                    color: AppColor.lightTextTertiary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isSearching ? 'No Results Found' : 'No Direct Messages Yet',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isSearching
                        ? 'No conversations found matching "${state.searchQuery}"'
                        : 'Start a 1-to-1 conversation with your peers to connect & collaborate.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.lightTextSecondary,
                    ),
                  ),
                  if (!isSearching) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _startNewChat,
                      icon: const Icon(Icons.add_comment_rounded, size: 18),
                      label: const Text('Start a Chat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async =>
              context.read<ChatListBloc>().add(const RefreshChatListEvent()),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: state.filteredDirectChats.length,
            separatorBuilder: (context, index) => const SizedBox(height: 2),
            itemBuilder: (context, index) {
              final conv = state.filteredDirectChats[index];
              return ChatHubConversationTile(
                conversation: conv,
                onTap: () async {
                  if (!PaywallGateHelper.checkPro(
                    context,
                    message: 'Upgrade to Pro to chat with peers.',
                  )) {
                    return;
                  }
                  await Navigator.pushNamed(
                    context,
                    AppRoutes.directChat,
                    arguments: {
                      'chat_id': conv.id,
                      'peer_id': conv.otherUser?.id,
                      'peer_name': conv.otherUser?.displayName,
                      'peer_avatar': conv.otherUser?.profilePhotoUrl,
                    },
                  );
                  if (context.mounted) {
                    context.read<ChatListBloc>().add(
                      const RefreshChatListEvent(),
                    );
                  }
                },
              );
            },
          ),
        );
      },
    );
  }

  List<CircleEntity> _resolveAllMyCircles(
    List<CircleEntity> blocCircles,
    ProfileEntity? profile,
  ) {
    final circlesMap = <String, CircleEntity>{};
    for (final c in blocCircles) {
      if (c.id.isNotEmpty) {
        circlesMap[c.id] = c;
      }
    }

    if (profile?.circleMemberships != null) {
      for (final m in profile!.circleMemberships) {
        if (m.circleId.isNotEmpty && !circlesMap.containsKey(m.circleId)) {
          circlesMap[m.circleId] = CircleEntity(
            id: m.circleId,
            name: m.circleName,
            slug: m.circleSlug,
            membershipStatus: m.memberStatus ?? 'approved',
          );
        }
      }
    }

    if (profile?.activeCircle != null &&
        profile!.activeCircle!.id.isNotEmpty &&
        !circlesMap.containsKey(profile.activeCircle!.id)) {
      circlesMap[profile.activeCircle!.id] = CircleEntity(
        id: profile.activeCircle!.id,
        name: profile.activeCircle!.name,
        slug: profile.activeCircle!.slug,
        city: profile.activeCircle!.city?.name,
        membershipStatus: 'approved',
      );
    }

    return circlesMap.values.toList();
  }

  Widget _buildCirclesTab(BuildContext context) {
    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        if (state.status == CirclesStatus.loading) {
          return const ChatShimmerLoading();
        }

        final profile = context.watch<ProfileBloc>().state.profile;
        final allCircles = _resolveAllMyCircles(state.myCircles, profile);

        if (allCircles.isEmpty) {
          return ChatEmptyView(
            icon: Icons.groups_rounded,
            title: 'No Joined Circles',
            subtitle:
                'Join circles to participate in group discussions with circle members.',
            actionLabel: 'Explore Circles',
            onAction: () => Navigator.pushNamed(context, AppRoutes.circles),
          );
        }
        return RefreshIndicator(
          onRefresh: () async =>
              context.read<CirclesBloc>().add(const CirclesFetchRequested()),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: allCircles.length,
            separatorBuilder: (context, index) => const SizedBox(height: 2),
            itemBuilder: (context, index) {
              final circle = allCircles[index];
              return ChatHubCircleTile(
                circle: circle,
                onOpenChat: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.circleChat,
                    arguments: {
                      'circle_id': circle.id,
                      'circle_name': circle.name,
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
