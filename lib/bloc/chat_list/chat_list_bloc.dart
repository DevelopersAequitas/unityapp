import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_event.dart';
import 'package:unity/bloc/chat_list/chat_list_state.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';

import 'package:unity/services/event_bus_service.dart';

class ChatListBloc extends Bloc<ChatListEvent, ChatListState> {
  final ChatService _chatService;
  final ConnectionService _connectionService;
  final ChatCacheService _cacheService;
  Timer? _heartbeatTimer;
  StreamSubscription<AppEvent>? _eventSubscription;

  ChatListBloc({
    required ChatService chatService,
    required ConnectionService connectionService,
    required ChatCacheService cacheService,
  }) : _chatService = chatService,
       _connectionService = connectionService,
       _cacheService = cacheService,
       super(ChatListInitial()) {
    on<FetchChatList>(_onFetchChatList);
    on<SearchChatList>(_onSearchChatList);
    on<RefreshChatListSilently>(_onRefreshChatListSilently);
    on<OpenChatRequested>(_onOpenChatRequested);
    on<LoadMoreChatList>(_onLoadMoreChatList);

    // Initial fetch
    add(const FetchChatList());

    // Start background heartbeat (WhatsApp style)
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      add(RefreshChatListSilently());
    });

    // Automatically refresh chat list when a new chat event occurs
    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      if (event.type == AppEventType.newChat || event.type == AppEventType.refreshAll) {
        add(const FetchChatList(showLoading: false));
      }
    });
  }

  Future<void> _onFetchChatList(
    FetchChatList event,
    Emitter<ChatListState> emit,
  ) async {
    // Check if we have anything in the in-memory or disk cache before showing a shimmer
    final hasCache =
        _cacheService.isInitialized ||
        (await _cacheService.loadFromDisk()).isNotEmpty;

    if (event.showLoading && !hasCache) {
      emit(ChatListLoading());
    }

    await _fetchAndEmit(emit, page: 1);
  }

  Future<void> _onRefreshChatListSilently(
    RefreshChatListSilently event,
    Emitter<ChatListState> emit,
  ) async {
    await _fetchAndEmit(emit, page: 1);
  }

  Future<void> _onLoadMoreChatList(
    LoadMoreChatList event,
    Emitter<ChatListState> emit,
  ) async {
    if (state is! ChatListLoaded) return;
    final currentState = state as ChatListLoaded;
    if (currentState.hasReachedMax || currentState.isFetchingMore) return;

    emit(currentState.copyWith(isFetchingMore: true));
    await _fetchAndEmit(emit, page: currentState.currentPage + 1);
  }

  Future<void> _fetchAndEmit(
    Emitter<ChatListState> emit, {
    int page = 1,
  }) async {
    // 1. WhatsApp Effect: Try to load from DISK first for instant display
    if (state is ChatListInitial) {
      final cachedChats = await _cacheService.loadFromDisk();
      if (cachedChats.isNotEmpty) {
        final chatByUserId = <String, Chat>{};
        final List<MemberListItem> cachedMembers = [];

        for (final c in cachedChats) {
          final otherId = c.otherUser?.id ?? c.user2Id;
          if (otherId.isNotEmpty) {
            chatByUserId[otherId] = c;
            // Map Chat metadata to MemberListItem so UI has something to show immediately
            cachedMembers.add(
              MemberListItem(
                id: otherId,
                displayName: c.otherUser?.displayName ?? 'User',
                profilePhotoUrl: c.otherUser?.profilePhotoUrl,
                companyName: c.lastMessage?.content ?? 'Member',
              ),
            );
          }
        }

        // Sort cached members by their last message activity
        final sortedCached = _sortUsersByChatActivity(
          cachedMembers,
          chatByUserId,
        );

        emit(
          ChatListLoaded(
            users: sortedCached,
            filteredUsers: sortedCached,
            chatByUserId: chatByUserId,
            searchQuery: '',
          ),
        );
      }
    }

    try {
      final connections = await _connectionService
          .getMyConnections(); // connections usually not paginated in this app?
      final allChats = await _chatService.getChats(page: page, perPage: 20);

      final chatByUserId = page == 1
          ? <String, Chat>{}
          : Map<String, Chat>.from((state as ChatListLoaded).chatByUserId);
      for (final c in allChats) {
        final otherId = c.otherUser?.id ?? c.user2Id;
        if (otherId.isNotEmpty) {
          chatByUserId[otherId] = c;
        }
      }

      final List<MemberListItem> baseUsers = page == 1
          ? connections
          : (state is ChatListLoaded ? (state as ChatListLoaded).users : connections);

      final List<MemberListItem> mergedUsers = List<MemberListItem>.from(baseUsers);
      final existingUserIds = baseUsers.map((u) => u.id).toSet();

      for (final chat in allChats) {
        final otherId = chat.otherUser?.id ?? chat.user2Id;
        if (otherId.isNotEmpty && !existingUserIds.contains(otherId)) {
          mergedUsers.add(
            MemberListItem(
              id: otherId,
              displayName: chat.otherUser?.displayName ?? 'User',
              profilePhotoUrl: chat.otherUser?.profilePhotoUrl,
              city: chat.otherUser?.city,
              companyName: chat.otherUser?.companyName,
              designation: chat.otherUser?.designation,
              category: chat.otherUser?.category,
              lifeImpactedCount: chat.otherUser?.lifeImpactedCount,
            ),
          );
          existingUserIds.add(otherId);
        }
      }

      final sortedUsers = _sortUsersByChatActivity(mergedUsers, chatByUserId);
      final String currentQuery = state is ChatListLoaded
          ? (state as ChatListLoaded).searchQuery
          : '';

      final filtered = _applySearchFilter(
        sortedUsers,
        chatByUserId,
        currentQuery,
      );

      if (state is ChatListLoaded) {
        final currentState = state as ChatListLoaded;
        emit(
          currentState.copyWith(
            users: sortedUsers,
            filteredUsers: filtered,
            chatByUserId: chatByUserId,
            searchQuery: currentQuery,
            currentPage: page,
            hasReachedMax: allChats.length < 20,
            isFetchingMore: false,
          ),
        );
      } else {
        emit(
          ChatListLoaded(
            users: sortedUsers,
            filteredUsers: filtered,
            chatByUserId: chatByUserId,
            searchQuery: currentQuery,
            currentPage: page,
            hasReachedMax: allChats.length < 20,
            isFetchingMore: false,
          ),
        );
      }

      // 2. Persist to DISK for next app open
      if (page == 1) {
        _cacheService.refreshCache(chats: allChats, messagesByChat: {});
        _cacheService.saveToDisk();
        _cacheChatMessages(chatByUserId);
      }
    } catch (e) {
      // If we already have data from disk, don't show error screen, just log it
      if (state is! ChatListLoaded) {
        emit(ChatListError(e.toString()));
      } else {
        final currentState = state as ChatListLoaded;
        emit(currentState.copyWith(isFetchingMore: false));
      }
    }
  }

  Future<void> _onSearchChatList(
    SearchChatList event,
    Emitter<ChatListState> emit,
  ) async {
    if (state is! ChatListLoaded) return;
    final currentState = state as ChatListLoaded;

    final query = event.query.trim().toLowerCase();
    final filtered = _applySearchFilter(
      currentState.users,
      currentState.chatByUserId,
      query,
    );

    emit(currentState.copyWith(filteredUsers: filtered, searchQuery: query));
  }

  List<MemberListItem> _applySearchFilter(
    List<MemberListItem> users,
    Map<String, Chat> chatByUserId,
    String query,
  ) {
    if (query.isEmpty) return users;

    final filtered = users.where((u) {
      final name = u.displayName.toLowerCase();
      final company = (u.companyName ?? '').toLowerCase();
      return name.contains(query) || company.contains(query);
    }).toList();

    return _sortUsersByChatActivity(filtered, chatByUserId);
  }

  List<MemberListItem> _sortUsersByChatActivity(
    List<MemberListItem> users,
    Map<String, Chat> chatByUserId,
  ) {
    final sorted = List<MemberListItem>.from(users);

    DateTime? chatTimeFor(Chat? chat) => chat?.lastMessageAt ?? chat?.updatedAt;

    sorted.sort((a, b) {
      final chatA = chatByUserId[a.id];
      final chatB = chatByUserId[b.id];
      final timeA = chatTimeFor(chatA);
      final timeB = chatTimeFor(chatB);

      if (timeA == null && timeB == null) {
        return a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
      }
      if (timeA == null) return 1;
      if (timeB == null) return -1;
      return timeB.compareTo(timeA);
    });

    return sorted;
  }

  Future<void> _onOpenChatRequested(
    OpenChatRequested event,
    Emitter<ChatListState> emit,
  ) async {
    if (state is! ChatListLoaded) return;
    final currentState = state as ChatListLoaded;

    emit(currentState.copyWith(isOpeningChat: true));

    try {
      Chat? chat = currentState.chatByUserId[event.user.id];

      if (chat == null) {
        // Recovery logic from the original screen
        try {
          chat = await _chatService.createOrGetChatWithUser(event.user.id);
        } catch (_) {
          // Retry recovery logic
          final allChats = await _chatService.getChats();
          chat = allChats.firstWhere(
            (c) =>
                c.otherUser?.id == event.user.id ||
                c.user1Id == event.user.id ||
                c.user2Id == event.user.id,
            orElse: () => throw Exception('Unable to open chat'),
          );
        }
      }

      // Ensure otherUser info is populated (or completed) from the selected user.
      final missingOtherUser = chat.otherUser == null;
      final missingName = (chat.otherUser?.displayName.trim().isEmpty ?? true);
      final missingPhoto =
          (chat.otherUser?.profilePhotoUrl?.trim().isEmpty ?? true);

      if (missingOtherUser || missingName || missingPhoto) {
        chat = Chat(
          id: chat.id,
          user1Id: chat.user1Id,
          user2Id: chat.user2Id,
          createdAt: chat.createdAt,
          updatedAt: chat.updatedAt,
          lastMessageAt: chat.lastMessageAt,
          lastMessage: chat.lastMessage,
          unreadCount: chat.unreadCount,
          otherUser: ChatUser(
            id: chat.otherUser?.id ?? event.user.id,
            displayName: missingName
                ? event.user.displayName
                : chat.otherUser!.displayName,
            profilePhotoUrl: missingPhoto
                ? event.user.profilePhotoUrl
                : chat.otherUser!.profilePhotoUrl,
          ),
        );
      }

      emit(currentState.copyWith(isOpeningChat: false));
      emit(OpenChatSuccess(chat));
      // Immediately restore the loaded state so we stay on the list
      emit(currentState);
    } catch (e) {
      emit(
        currentState.copyWith(
          isOpeningChat: false,
          error: 'Unable to open chat. Please try again.',
        ),
      );
    }
  }

  Future<void> _cacheChatMessages(Map<String, Chat> chats) async {
    final messagesByChat = <String, List<ChatMessage>>{};
    for (final chat in chats.values) {
      try {
        final messages = await _chatService.getMessages(chat.id);
        if (messages.isNotEmpty) messagesByChat[chat.id] = messages;
      } catch (_) {}
    }
    _cacheService.initCache(
      chats: chats.values.toList(),
      messagesByChat: messagesByChat,
    );
  }

  @override
  Future<void> close() {
    _heartbeatTimer?.cancel();
    _eventSubscription?.cancel();
    return super.close();
  }
}
