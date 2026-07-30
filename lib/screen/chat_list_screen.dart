import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_event.dart';
import 'package:unity/bloc/chat_list/chat_list_state.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_remote_datasource.dart';
import 'package:unity/features/leadership_chat/data/repositories_impl/leadership_chat_repository_impl.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_circles_bloc.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/screen/circle_chat_list_screen.dart';
import 'package:unity/screen/leadership_circle_list_screen.dart';
import 'package:unity/widgets/chat_list_widgets/index.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class ChatListScreen extends StatefulWidget {
  final int initialIndex;
  const ChatListScreen({super.key, this.initialIndex = 0});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const textSecondary = Color(0xFF64748B);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => MyCirclesBloc(
            circleService: CircleService(),
            chatService: CircleChatService(),
            cacheService: CircleChatCacheService(),
          )..add(FetchMyCirclesEvent()),
        ),
        BlocProvider(
          create: (context) {
            final repository = LeadershipChatRepositoryImpl(
              LeadershipChatRemoteDataSourceImpl(ApiService()),
            );
            final cacheService = LeadershipChatCacheService();
            return LeadershipCirclesBloc(
              circleService: CircleService(),
              repository: repository,
              cacheService: cacheService,
            )..add(FetchLeadershipCirclesEvent());
          },
        ),
      ],
      child: BlocListener<ChatListBloc, ChatListState>(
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
        child: DefaultTabController(
          length: 3,
          initialIndex: widget.initialIndex,
          child: BlocBuilder<ChatListBloc, ChatListState>(
            builder: (context, state) {
              final isOpeningChat =
                  state is ChatListLoaded && state.isOpeningChat;

              return Stack(
                children: [
                  Scaffold(
                    backgroundColor: Colors.white,
                    appBar: SharedAppBar(
                      titleText: 'Message',
                      bottom: TabBar(
                        tabAlignment: TabAlignment.start,
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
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
                      children: [
                        _MessagesTabView(searchController: _searchController),
                        const CircleChatListScreen(),
                        const LeadershipCircleListScreen(),
                      ],
                    ),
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
        ),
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

        if (state is ChatListError && state is! ChatListLoaded) {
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
                  onTap: () async {
                    await AccessControlService.refreshFromServerIfPossible();
                    if (AccessControlService.isFreePeer) {
                      if (context.mounted) {
                        await showSubscriptionBottomSheet(context);
                      }
                      return;
                    }
                    if (context.mounted) {
                      context.read<ChatListBloc>().add(OpenChatRequested(user));
                    }
                  },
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

