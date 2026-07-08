import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';

class CircleChatCacheService {
  CircleChatCacheService._internal();
  static final CircleChatCacheService _instance = CircleChatCacheService._internal();
  factory CircleChatCacheService() => _instance;

  final Map<String, List<CircleChatMessage>> _messagesCache = {};
  final Map<String, List<CircleChatMessage>> _leadershipMessagesCache = {};
  List<CircleModel> _cachedCircles = [];

  List<CircleModel> getCachedCircles() => _cachedCircles;

  void setCachedCircles(List<CircleModel> circles) {
    _cachedCircles = List.from(circles);
  }

  List<CircleChatMessage> getCachedMessages(String circleId) {
    return _messagesCache[circleId] ?? [];
  }

  void setCachedMessages(String circleId, List<CircleChatMessage> messages) {
    _messagesCache[circleId] = List.from(messages);
  }

  List<CircleChatMessage> getCachedLeadershipMessages(String circleId) {
    return _leadershipMessagesCache[circleId] ?? [];
  }

  void setCachedLeadershipMessages(String circleId, List<CircleChatMessage> messages) {
    _leadershipMessagesCache[circleId] = List.from(messages);
  }

  void addMessageToCache(String circleId, CircleChatMessage message, {bool isLeadership = false}) {
    final cache = isLeadership ? _leadershipMessagesCache : _messagesCache;
    final list = cache[circleId] ?? [];
    if (!list.any((m) => m.id == message.id)) {
      list.insert(0, message);
      cache[circleId] = list;
    }
  }

  void clearCache() {
    _messagesCache.clear();
    _leadershipMessagesCache.clear();
    _cachedCircles.clear();
  }
}
