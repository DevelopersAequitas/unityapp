import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';

/// Simple in-memory cache for circle chats and messages
/// This ensures that when a user returns to a circle chat, they see previous messages
/// immediately instead of a loading spinner.
class CircleChatCacheService {
  static final CircleChatCacheService _instance = CircleChatCacheService._internal();

  // Cache storage: circleId -> messages list
  final Map<String, List<CircleChatMessage>> _messagesCache = {};
  final Map<String, List<CircleChatMessage>> _leadershipMessagesCache = {};
  
  // Cache storage for the list of circles
  List<CircleModel> _circlesCache = [];
  List<CircleModel> _leadershipCirclesCache = [];
  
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

  /// Get cached list of leadership circles
  List<CircleModel> getCachedLeadershipCircles() {
    return _leadershipCirclesCache;
  }

  /// Set/Refresh cached leadership circles
  void setCachedLeadershipCircles(List<CircleModel> circles) {
    _leadershipCirclesCache = List.from(circles);
  }

  /// Get cached messages for a specific circle
  List<CircleChatMessage> getCachedMessages(String circleId) {
    return _messagesCache[circleId] ?? [];
  }

  /// Set/Refresh messages for a circle in cache
  void setCachedMessages(String circleId, List<CircleChatMessage> messages) {
    _messagesCache[circleId] = List.from(messages);
  }

  /// Get cached leadership messages
  List<CircleChatMessage> getCachedLeadershipMessages(String circleId) {
    return _leadershipMessagesCache[circleId] ?? [];
  }

  /// Set/Refresh leadership messages
  void setCachedLeadershipMessages(String circleId, List<CircleChatMessage> messages) {
    _leadershipMessagesCache[circleId] = List.from(messages);
  }

  /// Add a single message to the cache (e.g. after sending)
  void addMessageToCache(String circleId, CircleChatMessage message, {bool isLeadership = false}) {
    final cache = isLeadership ? _leadershipMessagesCache : _messagesCache;
    if (!cache.containsKey(circleId)) {
      cache[circleId] = [];
    }
    // Check if message already exists to avoid duplicates
    if (!cache[circleId]!.any((m) => m.id == message.id)) {
      cache[circleId]!.insert(0, message); // Insert at top (newest)
    }
  }

  /// Clear the cache completely
  void clearCache() {
    _messagesCache.clear();
    _leadershipMessagesCache.clear();
    _circlesCache.clear();
    _leadershipCirclesCache.clear();
  }

  /// Remove cache for a specific circle
  void clearCircleCache(String circleId) {
    _messagesCache.remove(circleId);
    _leadershipMessagesCache.remove(circleId);
  }
}
