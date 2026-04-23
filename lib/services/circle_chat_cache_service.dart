import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';

/// Simple in-memory cache for circle chats and messages
/// This ensures that when a user returns to a circle chat, they see previous messages
/// immediately instead of a loading spinner.
class CircleChatCacheService {
  static final CircleChatCacheService _instance = CircleChatCacheService._internal();

  // Cache storage: circleId -> messages list
  final Map<String, List<CircleChatMessage>> _messagesCache = {};
  
  // Cache storage for the list of circles
  List<CircleModel> _circlesCache = [];
  
  CircleChatCacheService._internal();

  factory CircleChatCacheService() {
    return _instance;
  }

  /// Get cached list of circles
  List<CircleModel> getCachedCircles() {
    return _circlesCache;
  }

  /// Set/Refresh cached circles
  void setCachedCircles(List<CircleModel> circles) {
    _circlesCache = List.from(circles);
  }

  /// Get cached messages for a specific circle
  List<CircleChatMessage> getCachedMessages(String circleId) {
    return _messagesCache[circleId] ?? [];
  }

  /// Set/Refresh messages for a circle in cache
  void setCachedMessages(String circleId, List<CircleChatMessage> messages) {
    _messagesCache[circleId] = List.from(messages);
  }

  /// Add a single message to the cache (e.g. after sending)
  void addMessageToCache(String circleId, CircleChatMessage message) {
    if (!_messagesCache.containsKey(circleId)) {
      _messagesCache[circleId] = [];
    }
    // Check if message already exists to avoid duplicates
    if (!_messagesCache[circleId]!.any((m) => m.id == message.id)) {
      _messagesCache[circleId]!.insert(0, message); // Insert at top (newest)
    }
  }

  /// Clear the cache completely
  void clearCache() {
    _messagesCache.clear();
    _circlesCache.clear();
  }

  /// Remove cache for a specific circle
  void clearCircleCache(String circleId) {
    _messagesCache.remove(circleId);
  }
}
