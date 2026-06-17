import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/models/chat_models.dart';

/// Simple in-memory cache for chats and messages
/// This mirrors WhatsApp's approach: load early, cache, and update on new messages
class ChatCacheService {
  static final ChatCacheService _instance = ChatCacheService._internal();

  // Cache storage
  Map<String, Chat> _chatsCache = {}; // chatId -> Chat
  Map<String, List<ChatMessage>> _messagesCache = {}; // chatId -> messages list
  bool _isInitialized = false;
  DateTime? _lastCacheRefresh;

  ChatCacheService._internal();

  factory ChatCacheService() {
    return _instance;
  }

  /// Initialize cache with initial data (call this once at app startup)
  void initCache({
    required List<Chat> chats,
    required Map<String, List<ChatMessage>> messagesByChat,
  }) {
    _chatsCache = {for (var chat in chats) chat.id: chat};
    _messagesCache = Map.from(messagesByChat);
    _isInitialized = true;
    _lastCacheRefresh = DateTime.now();
  }

  /// Get all cached chats
  List<Chat> getCachedChats() {
    return _chatsCache.values.toList();
  }

  /// Get cached messages for a specific chat
  List<ChatMessage> getCachedMessages(String chatId) {
    return _messagesCache[chatId] ?? [];
  }

  /// Add or update a chat in cache
  void updateChat(Chat chat) {
    _chatsCache[chat.id] = chat;
  }

  /// Add a message to the cache for a chat
  void addMessageToCache(String chatId, ChatMessage message) {
    if (_messagesCache[chatId] == null) {
      _messagesCache[chatId] = [];
    }
    _messagesCache[chatId]!.removeWhere((m) => m.id == message.id);
    _messagesCache[chatId]!.add(message);
  }

  /// Add multiple messages to cache
  void addMessagesToCache(String chatId, List<ChatMessage> messages) {
    if (_messagesCache[chatId] == null) {
      _messagesCache[chatId] = [];
    }
    final existingIds = _messagesCache[chatId]!.map((m) => m.id).toSet();
    for (var m in messages) {
      if (!existingIds.contains(m.id)) {
        _messagesCache[chatId]!.add(m);
      }
    }
  }

  /// Replace all cached messages for a chat (used after merge/poll)
  void replaceMessagesInCache(String chatId, List<ChatMessage> messages) {
    _messagesCache[chatId] = List.from(messages);
  }

  /// Refresh entire cache (e.g., after loading fresh data from API)
  void refreshCache({
    required List<Chat> chats,
    required Map<String, List<ChatMessage>> messagesByChat,
  }) {
    _chatsCache = {for (var chat in chats) chat.id: chat};
    _messagesCache = Map.from(messagesByChat);
    _lastCacheRefresh = DateTime.now();
  }

  /// Clear the cache completely
  void clearCache() {
    _chatsCache.clear();
    _messagesCache.clear();
    _isInitialized = false;
  }

  /// Check if cache is initialized
  bool get isInitialized => _isInitialized;

  /// Get cache refresh timestamp
  DateTime? get lastRefreshTime => _lastCacheRefresh;

  /// Get chat count
  int getChatCount() => _chatsCache.length;

  /// Get total message count
  int getTotalMessageCount() {
    int total = 0;
    _messagesCache.forEach((_, messages) {
      total += messages.length;
    });
    return total;
  }

  // --- PERSISTENCE LOGIC ---
  static const String _chatsDiskKey = 'persist_chats_v1';

  /// Saves the current chats in the cache to permanent storage
  Future<void> saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Chat> chats = getCachedChats();
      final String encoded = jsonEncode(chats.map((c) => c.toJson()).toList());
      await prefs.setString(_chatsDiskKey, encoded);
    } catch (e) {
      debugPrint('Error saving chats to disk: $e');
    }
  }

  /// Loads chats from permanent storage into the cache
  Future<List<Chat>> loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? encoded = prefs.getString(_chatsDiskKey);
      
      if (encoded == null || encoded.isEmpty) return [];

      final List<dynamic> decoded = jsonDecode(encoded);
      final List<Chat> chats = decoded.map((item) => Chat.fromJson(item)).toList();
      
      // Seed the in-memory cache
      _chatsCache = {for (var chat in chats) chat.id: chat};
      _isInitialized = true;
      
      return chats;
    } catch (e) {
      debugPrint('Error loading chats from disk: $e');
      return [];
    }
  }
}
