import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';

import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/screen/circle_chat_list_screen.dart';

class ChatListScreen extends StatefulWidget {
  final int initialIndex;
  const ChatListScreen({super.key, this.initialIndex = 0});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  final ConnectionService _connectionService = ConnectionService();
  final ChatCacheService _cacheService = ChatCacheService();
  final TextEditingController _searchController = TextEditingController();

  // Cache static variables to avoid loading spinner every time user opens the screen
  static List<MemberListItem>? _cachedUsers;
  static Map<String, Chat>? _cachedChatByUserId;

  List<MemberListItem> _users = _cachedUsers ?? [];
  List<MemberListItem> _filteredUsers = _cachedUsers ?? [];
  Map<String, Chat> _chatByUserId = _cachedChatByUserId ?? {};
  late bool _isLoading = _cachedUsers == null;
  bool _isOpeningChat = false;
  bool _isCachingMessages = false;
  String? _error;
  late bool _isCacheReady =
      _cachedUsers != null; // Track if initial cache is ready

  /// Lightweight periodic refresh so that new messages and unread
  /// counts appear automatically while the user is on the messages
  /// list, without needing to manually refresh.
  Timer? _refreshTimer;
  bool _isRefreshingSilently = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_applySearch);

    // Periodically refresh chats/unread counts while this screen is open.
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || _isLoading || _isRefreshingSilently) return;
      _isRefreshingSilently = true;
      _loadData(showLoading: false).whenComplete(() {
        _isRefreshingSilently = false;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData({bool showLoading = true}) async {
    // If we already have cache, don't show loading spinner overlaying the data
    if (showLoading && _cachedUsers == null) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final connections = await _connectionService.getMyConnections();
      final allChats = await _chatService.getChats();
      if (!mounted) return;

      final chatByUserId = <String, Chat>{};
      for (final c in allChats) {
        final otherId = c.otherUser?.id ?? c.user2Id;
        if (otherId.isNotEmpty) {
          chatByUserId[otherId] = c;
        }
      }

      setState(() {
        // Sort so that chats with most recent activity appear at the top.
        _chatByUserId = chatByUserId;
        _users = _sortUsersByChatActivity(connections, _chatByUserId);
        _filteredUsers = _users;

        // Update static cache
        _cachedUsers = _users;
        _cachedChatByUserId = _chatByUserId;

        _isLoading = false;
        _error = null;
      });

      // On initial load (first time), wait for cache to be ready
      // On subsequent refreshes, load cache in background
      if (!_isCacheReady) {
        await _cacheChatMessages(chatByUserId);
        if (mounted) {
          setState(() {
            _isCacheReady = true;
          });
        }
        debugPrint(
          '✅ Initial cache load complete - messages ready for instant display!',
        );
      } else {
        // Background refresh for subsequent loads
        _cacheChatMessages(chatByUserId);
      }
    } catch (e) {
      if (!mounted) return;
      if (showLoading) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// Load and cache messages for all chats
  /// On initial load: waits for completion so cache is ready immediately
  /// On refreshes: runs in background for updated data
  Future<void> _cacheChatMessages(Map<String, Chat> chats) async {
    if (chats.isEmpty || _isCachingMessages) return;

    _isCachingMessages = true;
    final startTime = DateTime.now();

    try {
      final messagesByChat = <String, List<ChatMessage>>{};
      int successfulChats = 0;

      // Load messages for each chat
      for (final chat in chats.values) {
        try {
          final messages = await _chatService.getMessages(chat.id);
          if (messages.isNotEmpty) {
            messagesByChat[chat.id] = messages;
            successfulChats++;
          }
        } catch (e) {
          // Skip individual chat message load failures, continue with others
          debugPrint('Failed to load messages for chat ${chat.id}: $e');
        }
      }

      // Initialize cache with loaded data
      if (mounted) {
        _cacheService.initCache(
          chats: chats.values.toList(),
          messagesByChat: messagesByChat,
        );
        final elapsed = DateTime.now().difference(startTime);
        debugPrint(
          '📦 Chat cache updated: ${_cacheService.getChatCount()} chats, '
          '${_cacheService.getTotalMessageCount()} messages cached (${elapsed.inMilliseconds}ms)',
        );
      }
    } catch (e) {
      debugPrint('❌ Error caching chat messages: $e');
    } finally {
      _isCachingMessages = false;
    }
  }

  void _applySearch() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _filteredUsers = _users);
      return;
    }

    setState(() {
      final filtered = _users.where((u) {
        final name = u.displayName.toLowerCase();
        final company = (u.companyName ?? '').toLowerCase();
        return name.contains(query) || company.contains(query);
      }).toList();

      // Preserve "recent chat on top" ordering inside search results.
      _filteredUsers = _sortUsersByChatActivity(filtered, _chatByUserId);
    });
  }

  static const _bg = Color(0xFFFFFFFF);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textSecondary = Color(0xFF64748B);
  static const _textMuted = Color(0xFF94A3B8);
  static const _accentBlue = Color(0xFF3B82F6);
  static const _onlineGreen = Color(0xFF22C55E);

  static const _appBarGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF6366F1), Color(0xFF3B82F6), Color(0xFF0EA5E9)],
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialIndex,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: _bg,
            appBar: SharedAppBar(
              titleText: 'Message',
              bottom: TabBar(
                indicatorColor: AppColor.primary,
                indicatorWeight: 3,
                labelColor: AppColor.primary,
                unselectedLabelColor: _textSecondary,
                labelStyle: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700),
                unselectedLabelStyle: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500),
                tabs: const [
                  Tab(text: 'Messages'),
                  Tab(text: 'Circle Chat'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _buildMessagesTab(),
                const CircleChatListScreen(),
              ],
            ),
          ),
          if (_isOpeningChat)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessagesTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          child: TextField(
            controller: _searchController,
            style: AppTypography.body.withColor(_textPrimary),
            decoration: InputDecoration(
              hintText: 'Search',
              hintStyle: AppTypography.body.withColor(_textMuted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _textMuted,
                size: 22,
              ),
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  /// Sort a list of users so that the ones with the most recent chat
  /// activity (last message sent/received) appear first.
  /// Users without a chat are placed at the bottom, sorted by name.
  List<MemberListItem> _sortUsersByChatActivity(
    List<MemberListItem> users,
    Map<String, Chat> chatByUserId,
  ) {
    final sorted = List<MemberListItem>.from(users);

    DateTime? chatTimeFor(Chat? chat) {
      return chat?.lastMessageAt ?? chat?.updatedAt;
    }

    sorted.sort((a, b) {
      final chatA = chatByUserId[a.id];
      final chatB = chatByUserId[b.id];
      final timeA = chatTimeFor(chatA);
      final timeB = chatTimeFor(chatB);

      // Both have no chat: sort alphabetically by name
      if (timeA == null && timeB == null) {
        return a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
      }

      // Users with chats come before users without chats
      if (timeA == null) return 1;
      if (timeB == null) return -1;

      // More recent chat first
      return timeB.compareTo(timeA);
    });

    return sorted;
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: const AlwaysStoppedAnimation<Color>(_textPrimary),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading',
              style: AppTypography.bodySmall.withColor(_textMuted),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Text(
          'Something went wrong',
          style: AppTypography.body.withColor(_textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_filteredUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.forum_outlined, size: 56, color: _textMuted),
            const SizedBox(height: 20),
            Text(
              'No connections yet',
              style: AppTypography.titleSmall.withColor(_textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Connect with members from My Peers to message them.',
                style: AppTypography.bodySmall.withColor(_textMuted),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _filteredUsers.length,
      itemBuilder: (context, index) => _buildUserTile(_filteredUsers[index]),
    );
  }

  Widget _buildUserTile(MemberListItem user) {
    final chat = _chatByUserId[user.id];
    final title = user.displayName;
    final subtitle =
        chat?.lastMessage?.content ??
        user.companyName ??
        user.city ??
        'Tap to message';
    final time = chat?.lastMessage?.formattedTime() ?? '';
    final unreadCount = chat?.unreadCount ?? 0;
    final hasUnread = unreadCount > 0;

    return InkWell(
      onTap: () => _openChat(user),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: AppAvatarSizes.large,
              backgroundColor: const Color(0xFFE2E8F0),
              backgroundImage:
                  (user.profilePhotoUrl != null &&
                      (user.profilePhotoUrl ?? '').isNotEmpty)
                  ? NetworkImage(user.profilePhotoUrl!)
                  : null,
              child:
                  (user.profilePhotoUrl == null ||
                      (user.profilePhotoUrl ?? '').isEmpty)
                  ? Text(
                      title.isNotEmpty ? title[0].toUpperCase() : '?',
                      style: AppTypography.headingMedium.withColor(
                        _textSecondary,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.listTitle.semiBold.withColor(
                      _textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.listSubtitle.withColor(_textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (time.isNotEmpty)
                  Text(
                    time,
                    style: AppTypography.caption.withColor(_textMuted),
                  ),
                if (hasUnread) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _accentBlue,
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

  Future<void> _openChat(MemberListItem user) async {
    if (_isOpeningChat) return;

    Chat? chat = _chatByUserId[user.id];
    if (chat == null) {
      setState(() => _isOpeningChat = true);
      try {
        chat = await _chatService.createOrGetChatWithUser(user.id);
        if (!mounted) return;
        setState(() {
          _chatByUserId[user.id] = chat!;
          _isOpeningChat = false;
        });
      } catch (e) {
        // Some backend issues can still create the chat successfully but
        // respond with a generic "Server Error". In that case, a second tap
        // usually works because the chat already exists. To avoid forcing the
        // user to tap twice, try to recover by reloading chats and checking
        // if the conversation was actually created.
        try {
          final allChats = await _chatService.getChats();
          final recoveredChat = allChats.firstWhere(
            (c) =>
                c.otherUser?.id == user.id ||
                c.user1Id == user.id ||
                c.user2Id == user.id,
            orElse: () => Chat(
              id: '',
              user1Id: '',
              user2Id: '',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );

          if (recoveredChat.id.isNotEmpty) {
            if (!mounted) return;
            setState(() {
              _chatByUserId[user.id] = recoveredChat;
              _isOpeningChat = false;
            });
            chat = recoveredChat;
          } else {
            if (!mounted) return;
            setState(() => _isOpeningChat = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Unable to open chat. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }
        } catch (_) {
          if (!mounted) return;
          setState(() => _isOpeningChat = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to open chat. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
    }

    if (!mounted) return;

    // Ensure chat has otherUser for display (API may not return it for new chats)
    // and make sure we carry over the latest profile photo from the member list.
    Chat chatToShow = chat;
    final existingOther = chatToShow.otherUser;
    final shouldUpdateOtherUser =
        existingOther == null ||
        (existingOther.profilePhotoUrl == null ||
                existingOther.profilePhotoUrl!.isEmpty) &&
            (user.profilePhotoUrl != null && user.profilePhotoUrl!.isNotEmpty);

    if (shouldUpdateOtherUser) {
      chatToShow = Chat(
        id: chatToShow.id,
        user1Id: chatToShow.user1Id,
        user2Id: chatToShow.user2Id,
        createdAt: chatToShow.createdAt,
        updatedAt: chatToShow.updatedAt,
        lastMessageAt: chatToShow.lastMessageAt,
        lastMessage: chatToShow.lastMessage,
        unreadCount: chatToShow.unreadCount,
        otherUser: ChatUser(
          id: user.id,
          displayName: user.displayName,
          profilePhotoUrl: user.profilePhotoUrl,
        ),
      );
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(chat: chatToShow)),
    );

    // When returning from the chat, reload chats so unread counts update
    // immediately (no blue dot / unread badge after messages are viewed).
    if (mounted) {
      _loadData();
    }
  }
}
