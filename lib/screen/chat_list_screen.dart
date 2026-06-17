import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/bloc/chat_list/chat_list_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_event.dart';
import 'package:unity/bloc/chat_list/chat_list_state.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/screen/circle_chat_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';

import 'package:unity/screen/select_contact_screen.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/chat_list_widgets/index.dart';

class ChatListScreen extends StatefulWidget {
  final int initialIndex;
  const ChatListScreen({super.key, this.initialIndex = 0});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;
  bool _showFAB = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialIndex,
    );
    _tabController.addListener(() {
      setState(() {
        _showFAB = _tabController.index == 0;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const textSecondary = Color(0xFF64748B);

    return BlocListener<ChatListBloc, ChatListState>(
      listener: (context, state) {
        if (state is OpenChatSuccess) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ChatScreen(chat: state.chat)),
          ).then((_) {
            if (context.mounted) {
              context.read<ChatListBloc>().add(
                const FetchChatList(showLoading: false),
              );
            }
          });
        } else if (state is ChatListLoaded && state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: Colors.red),
          );
        }
      },
      child: BlocBuilder<ChatListBloc, ChatListState>(
        builder: (context, state) {
          final isOpeningChat = state is ChatListLoaded && state.isOpeningChat;

          return Stack(
            children: [
              Scaffold(
                backgroundColor: Colors.white,
                appBar: SharedAppBar(
                  titleText: 'Message',
                  bottom: TabBar(
                    controller: _tabController,
                    tabAlignment: TabAlignment.start,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                    indicatorColor: AppColor.primary,
                    indicatorWeight: 3,
                    labelColor: AppColor.primary,
                    unselectedLabelColor: textSecondary,
                    labelStyle: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    isScrollable: true,
                    tabs: const [
                      Tab(text: 'Messages'),
                      Tab(text: 'Circle Chat'),
                      Tab(text: 'Leaders Chat'),
                    ],
                  ),
                ),
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    _MessagesTabView(searchController: _searchController),
                    const _CircleChatTabView(),
                    const _LeadersChatTabView(),
                  ],
                ),
                floatingActionButton: _showFAB
                    ? FloatingActionButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SelectContactScreen(
                                chatListBloc: context.read<ChatListBloc>(),
                              ),
                            ),
                          );
                        },
                        backgroundColor: AppColor.primary,
                        child: const Icon(
                          Iconsax.message_add,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              if (isOpeningChat)
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MessagesTabView extends StatelessWidget {
  final TextEditingController searchController;
  const _MessagesTabView({required this.searchController});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ChatSearchBar(
          controller: searchController,
          onChanged: (value) =>
              context.read<ChatListBloc>().add(SearchChatList(value)),
        ),
        const Expanded(child: _ChatListView()),
      ],
    );
  }
}

class _ChatListView extends StatefulWidget {
  const _ChatListView();

  @override
  State<_ChatListView> createState() => _ChatListViewState();
}

class _ChatListViewState extends State<_ChatListView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<ChatListBloc>().state;
      if (state is ChatListLoaded) {
        context.read<ChatListBloc>().add(LoadMoreChatList());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatListBloc, ChatListState>(
      buildWhen: (previous, current) => current is! OpenChatSuccess,
      builder: (context, state) {
        if (state is ChatListLoading) {
          return const ChatListShimmer();
        }

        if (state is ChatListError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Something went wrong'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      context.read<ChatListBloc>().add(const FetchChatList()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (state is ChatListLoaded) {
          if (state.filteredUsers.isEmpty && state.searchQuery.isEmpty) {
            return const ChatListEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ChatListBloc>().add(
                const FetchChatList(showLoading: false),
              );
              await context.read<ChatListBloc>().stream.firstWhere(
                (s) => s is ChatListLoaded,
              );
            },
            color: AppColor.primary,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 8, bottom: 80),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.hasReachedMax
                  ? state.filteredUsers.length
                  : state.filteredUsers.length + 1,
              itemBuilder: (context, index) {
                if (index >= state.filteredUsers.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                final user = state.filteredUsers[index];
                final chat = state.chatByUserId[user.id];

                return ChatListTile(
                  user: user,
                  chat: chat,
                  onTap: () =>
                      context.read<ChatListBloc>().add(OpenChatRequested(user)),
                );
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _CircleChatTabView extends StatefulWidget {
  const _CircleChatTabView();

  @override
  State<_CircleChatTabView> createState() => _CircleChatTabViewState();
}

class _CircleChatTabViewState extends State<_CircleChatTabView> {
  final TextEditingController _searchController = TextEditingController();
  List<CircleModel> _circles = [];
  List<CircleModel> _filteredCircles = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCircles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCircles() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await CircleService().fetchMyCircles();
      if (!mounted) return;
      setState(() {
        _circles = list;
        _filteredCircles = _filter(list, _searchController.text);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<CircleModel> _filter(List<CircleModel> list, String query) {
    if (query.isEmpty) return list;
    final lower = query.toLowerCase();
    return list
        .where(
          (c) =>
              c.name.toLowerCase().contains(lower) ||
              c.tagline.toLowerCase().contains(lower),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    const textSecondary = Color(0xFF64748B);

    return Column(
      children: [
        ChatSearchBar(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _filteredCircles = _filter(_circles, value);
            });
          },
        ),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColor.primary),
                )
              : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadCircles,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _filteredCircles.isEmpty
              ? const Center(
                  child: Text(
                    'No circles found',
                    style: TextStyle(color: textSecondary, fontSize: 15),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadCircles,
                  color: AppColor.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _filteredCircles.length,
                    itemBuilder: (context, index) {
                      final circle = _filteredCircles[index];
                      return CircleChatTile(
                        circle: circle,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CircleChatScreen(circle: circle),
                            ),
                          ).then((_) => _loadCircles());
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class CircleChatTile extends StatelessWidget {
  final CircleModel circle;
  final VoidCallback onTap;

  const CircleChatTile({super.key, required this.circle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const textPrimary = Color(0xFF0F172A);
    const textSecondary = Color(0xFF64748B);
    const textMuted = Color(0xFF94A3B8);
    const accentBlue = Color(0xFF3B82F6);

    final title = circle.name;
    final subtitleText = circle.tagline;
    final lastMsg = circle.lastMessage;

    final time = circle.lastMessageTime != null
        ? DateFormat('h:mm a').format(circle.lastMessageTime!.toLocal())
        : '';
    final unreadCount = circle.unreadCount;
    final hasUnread = unreadCount > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CircleDetailsScreen(circle: circle),
                  ),
                );
              },
              child: AppAvatarSizes.createWithFallback(
                imageUrl: circle.icon,
                userName: circle.name,
                size: AppAvatarSizes.large,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.listTitle.semiBold.withColor(
                      textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lastMsg != null && lastMsg.isNotEmpty
                        ? lastMsg
                        : subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: lastMsg != null && lastMsg.isNotEmpty
                          ? textPrimary
                          : textSecondary,
                      fontWeight: lastMsg != null && lastMsg.isNotEmpty
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (time.isNotEmpty)
                  Text(time, style: AppTypography.caption.withColor(textMuted)),
                if (hasUnread) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accentBlue,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: AppTypography.captionSmall.withColor(Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LeadersChatTabView extends StatefulWidget {
  const _LeadersChatTabView();

  @override
  State<_LeadersChatTabView> createState() => _LeadersChatTabViewState();
}

class _LeadersChatTabViewState extends State<_LeadersChatTabView> {
  final TextEditingController _searchController = TextEditingController();
  List<CircleModel> _circles = [];
  List<CircleModel> _filteredCircles = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCircles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _LeadersChatTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadCircles();
  }

  Future<void> _loadCircles() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await CircleService().fetchMyLeadershipCircles();
      if (!mounted) return;
      setState(() {
        _circles = list;
        _filteredCircles = _filter(list, _searchController.text);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<CircleModel> _filter(List<CircleModel> list, String query) {
    if (query.isEmpty) return list;
    final lower = query.toLowerCase();
    return list
        .where(
          (c) =>
              c.name.toLowerCase().contains(lower) ||
              c.tagline.toLowerCase().contains(lower),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    const textSecondary = Color(0xFF64748B);

    return Column(
      children: [
        ChatSearchBar(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _filteredCircles = _filter(_circles, value);
            });
          },
        ),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColor.primary),
                )
              : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadCircles,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _filteredCircles.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Text(
                      'You are not a leadership member of any circle.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textSecondary, fontSize: 15),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadCircles,
                  color: AppColor.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _filteredCircles.length,
                    itemBuilder: (context, index) {
                      final circle = _filteredCircles[index];
                      return CircleChatTile(
                        circle: circle,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CircleChatScreen(
                                circle: circle,
                                initialIsLeadership: true,
                              ),
                            ),
                          ).then((_) => _loadCircles());
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
