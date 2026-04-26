import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/models/circle_model.dart';

/// Simple in-memory cache for leadership chats and messages
/// This ensures that when a user returns to a leadership chat, they see previous messages
/// immediately instead of a loading spinner.
class LeadershipChatCacheService {
  static final LeadershipChatCacheService _instance = LeadershipChatCacheService._internal();

  // Cache storage: circleId -> messages list
  final Map<String, List<LeadershipMessage>> _messagesCache = {};
  
  // Cache storage for the list of circles
  List<CircleModel> _circlesCache = [];
  
  LeadershipChatCacheService._internal();

  factory LeadershipChatCacheService() {
    return _instance;
  }

  /// Get cached list of leadership circles
  List<CircleModel> getCachedCircles() {
    return _circlesCache;
  }

  /// Set/Refresh cached leadership circles
  void setCachedCircles(List<CircleModel> circles) {
    _circlesCache = List.from(circles);
  }

  /// Get cached messages for a specific circle
  List<LeadershipMessage> getCachedMessages(String circleId) {
    return _messagesCache[circleId] ?? [];
  }

  /// Set/Refresh messages for a circle in cache
  void setCachedMessages(String circleId, List<LeadershipMessage> messages) {
    _messagesCache[circleId] = List.from(messages);
  }

  /// Add a single message to the cache (e.g. after sending)
  void addMessageToCache(String circleId, LeadershipMessage message) {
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
