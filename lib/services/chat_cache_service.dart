import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/models/chat_models.dart';

class ChatCacheService {
  ChatCacheService._internal();
  static final ChatCacheService _instance = ChatCacheService._internal();
  factory ChatCacheService() => _instance;

  final Map<String, List<ChatMessage>> _messagesCache = {};
  List<Chat> _cachedChats = [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  void updateChat(Chat chat) {
    final idx = _cachedChats.indexWhere((c) => c.id == chat.id);
    if (idx != -1) {
      _cachedChats[idx] = chat;
    } else {
      _cachedChats.add(chat);
    }
  }

  void addMessagesToCache(String chatId, List<ChatMessage> messages) {
    _messagesCache[chatId] = List.from(messages);
  }

  List<ChatMessage> getCachedMessages(String chatId) {
    return _messagesCache[chatId] ?? [];
  }

  void setCachedMessages(String chatId, List<ChatMessage> messages) {
    _messagesCache[chatId] = List.from(messages);
  }

  void addMessageToCache(String chatId, ChatMessage message) {
    final list = _messagesCache[chatId] ?? [];
    if (!list.any((m) => m.id == message.id)) {
      list.insert(0, message);
      _messagesCache[chatId] = list;
    }
  }

  void refreshCache({required List<Chat> chats, required Map<String, List<ChatMessage>> messagesByChat}) {
    _cachedChats = List.from(chats);
    messagesByChat.forEach((key, value) {
      _messagesCache[key] = List.from(value);
    });
    _isInitialized = true;
  }

  void initCache({required List<Chat> chats, required Map<String, List<ChatMessage>> messagesByChat}) {
    refreshCache(chats: chats, messagesByChat: messagesByChat);
  }

  Future<List<Chat>> loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('cached_chats');
      if (raw == null) return [];
      final decoded = jsonDecode(raw) as List;
      _cachedChats = decoded.map((c) => Chat.fromJson(c as Map<String, dynamic>)).toList();
      _isInitialized = true;
      return _cachedChats;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = _cachedChats.map((c) => c.toJson()).toList();
      await prefs.setString('cached_chats', jsonEncode(serialized));
      _isInitialized = true;
    } catch (_) {}
  }

  void clearCache() {
    _messagesCache.clear();
    _cachedChats.clear();
    _isInitialized = false;
  }
}
