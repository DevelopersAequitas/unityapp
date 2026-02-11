import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  final ConnectionService _connectionService = ConnectionService();
  final TextEditingController _searchController = TextEditingController();

  List<MemberListItem> _users = [];
  List<MemberListItem> _filteredUsers = [];
  Map<String, Chat> _chatByUserId = {};
  bool _isLoading = true;
  bool _isOpeningChat = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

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
        _users = connections;
        _filteredUsers = connections;
        _chatByUserId = chatByUserId;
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

  void _applySearch() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _filteredUsers = _users);
      return;
    }

    setState(() {
      _filteredUsers = _users.where((u) {
        final name = u.displayName.toLowerCase();
        final company = (u.companyName ?? '').toLowerCase();
        return name.contains(query) || company.contains(query);
      }).toList();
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
    return Stack(
      children: [
        Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _appBarGradient),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Message',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(fontSize: 15, color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'Search',
                hintStyle: const TextStyle(color: _textMuted, fontSize: 15),
                prefixIcon: const Icon(Icons.search_rounded, color: _textMuted, size: 22),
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
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: _accentBlue,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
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
    );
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
            const Text(
              'Loading',
              style: TextStyle(fontSize: 14, color: _textMuted),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return const Center(
        child: Text(
          'Something went wrong',
          style: TextStyle(fontSize: 15, color: _textSecondary),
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
            const Text(
              'No connections yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Connect with members from My Peers to message them.',
                style: TextStyle(fontSize: 14, color: _textMuted),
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
    final subtitle = chat?.lastMessage?.content ??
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
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFE2E8F0),
                  backgroundImage: (user.profilePhotoUrl != null &&
                          (user.profilePhotoUrl ?? '').isNotEmpty)
                      ? NetworkImage(user.profilePhotoUrl!)
                      : null,
                  child: (user.profilePhotoUrl == null ||
                          (user.profilePhotoUrl ?? '').isEmpty)
                      ? Text(
                          title.isNotEmpty ? title[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: _textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 20,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: _onlineGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: _textSecondary,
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
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _textMuted,
                    ),
                  ),
                if (hasUnread) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: _accentBlue,
                      shape: BoxShape.circle,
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
        if (!mounted) return;
        setState(() => _isOpeningChat = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open chat: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    if (!mounted) return;

    // Ensure chat has otherUser for display (API may not return it for new chats)
    Chat chatToShow = chat!;
    if (chatToShow.otherUser == null) {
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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(chat: chatToShow),
      ),
    );
  }
}

