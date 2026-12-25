part of '../talk_session.dart';

/// The latest chat messages, for the call screen.
extension TalkChat on TalkSession {
  static const _freshFor = Duration(minutes: 10);

  /// Newest first. An old message says nothing about the talk going on now.
  List<Json> get latestMessages {
    final since = DateTime.now().subtract(_freshFor);
    return [
      for (final (message, at) in _messages)
        if (at.isAfter(since)) message,
    ];
  }

  void showChat(bool open) {
    _chatOpen = open;
    unreadMessages = 0;
    emit();
  }

  /// Stands in for the live socket: a small check every 2 seconds, and less
  /// often in a full room.
  void _pollChat(int epoch) {
    _chatPoll = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!valid(epoch) || waiting || _events?.connected == true) return;
      if (count > TalkPeople._busyRoom && timer.tick % 3 != 0) return;
      unawaited(_refreshChat(epoch));
    });
  }

  Future<void> _refreshChat(int epoch) async {
    if (!chatAllowed || _loadingChat) return;
    _loadingChat = true;
    try {
      final data = await api.request(
        _action(ApiEndpoints.peersTalkMessages),
        query: {'per_page': 30, 'page': 1},
      );
      if (!valid(epoch)) return;
      receiveMessages(
        rows(data['items'] ?? data['messages']),
        isHistory: !_chatLoaded,
      );
      _chatLoaded = true;
      _chatStale = false;
    } catch (_) {
      // The next check tries again.
    } finally {
      if (valid(epoch)) _loadingChat = false;
    }
  }

  /// Adds new messages and updates the ones already here, such as their likes.
  /// [isHistory] is what was said before I came, which is not unread.
  void receiveMessages(List<Json> messages, {bool isHistory = false}) {
    final now = DateTime.now();
    final news = <Json>[];
    final byId = {
      for (final (message, at) in _messages) message['id']: (message, at),
    };
    for (final message in messages) {
      final id = message['id'];
      if (id == null) continue;
      if (byId[id] case (_, final at)?) {
        byId[id] = (message, at);
      } else if (_seenMessages.add(id.toString())) {
        final sent = DateTime.tryParse(message['created_at']?.toString() ?? '');
        byId[id] = (message, isHistory ? sent ?? now : now);
        news.add(message);
      }
    }
    String sentAt((Json, DateTime) m) => m.$1['created_at']?.toString() ?? '';
    _messages = byId.values.toList()
      ..sort((a, b) => sentAt(b).compareTo(sentAt(a)));
    if (_messages.length > 60) _messages = _messages.sublist(0, 60);
    if (!isHistory && !_chatOpen) {
      unreadMessages += news.where((message) => !isMine(message)).length;
    }
    emit();
  }

  /// Everything kept on this phone, newest first.
  List<Json> get chatMessages => [
    for (final (message, _) in _messages) message,
  ];

  bool isMine(Json message) {
    final me = snapshot['my_participant'];
    return me is Json && _owner(message) == me['user_id']?.toString();
  }
}
