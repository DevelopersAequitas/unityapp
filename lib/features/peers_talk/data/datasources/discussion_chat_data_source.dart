import 'dart:async';
import '../../../../core/constants/api_endpoints.dart';
import '../../talk_api.dart';
import '../../talk_session.dart';
import '../models/discussion_chat_model.dart';

/// Works only for the live session it was created in.
class DiscussionChatDataSource {
  DiscussionChatDataSource(this._session) : _sessionId = _session.session;
  final TalkSession _session;
  final String _sessionId;

  bool get isAvailable =>
      _session.session == _sessionId && _session.chatAllowed;
  bool get canPin => _session.manages;
  int get revision => _session.chatVersion;
  Iterable<ChatMessageModel> get latest =>
      _session.chatMessages.map(ChatMessageModel.new);
  String get _path => ApiEndpoints.peersTalkSessionAction(
    _sessionId,
    ApiEndpoints.peersTalkMessages,
  );

  /// Emits now and whenever the live session changes.
  Stream<void> watch() {
    late final StreamController<void> controller;
    void publish() {
      if (!controller.isClosed) controller.add(null);
    }

    controller = StreamController<void>(
      onListen: () {
        _session.addListener(publish);
        publish();
      },
      onCancel: () => _session.removeListener(publish),
    );
    return controller.stream;
  }

  Future<ChatPageModel> getPage(int page) async => ChatPageModel.fromJson(
    await _session.api.request(_path, query: {'per_page': 30, 'page': page}),
  );

  /// The answer is the message itself, so it shows without another request.
  Future<void> send(String text, {required bool pinned}) async => _show(
    await _session.api.post(_path, {
      'content': text,
      'is_pinned': canPin && pinned,
    }),
  );

  void _show(Json message) {
    if (isAvailable) _session.receiveMessages([message]);
  }

  Future<void> react(String messageId, String emoji) async {
    _show(
      await _session.api.post(
        ApiEndpoints.peersTalkMessageReact(_sessionId, segment(messageId)),
        {'emoji': emoji},
      ),
    );
  }
}
