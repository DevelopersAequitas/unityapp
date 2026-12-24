import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/constants/api_endpoints.dart';
import 'talk_api.dart';

/// Reverb uses the Pusher wire protocol. Only public connection settings
/// belong in build defines. Authentication is always sent to the Unity host.
class TalkEvents {
  TalkEvents(this.api, this.session, this.user, this.receive);
  final TalkApi api;
  final String session, user;
  final void Function(String type, Json payload) receive;
  static const host = String.fromEnvironment('PEERS_TALK_WS_HOST');
  static const key = String.fromEnvironment('PEERS_TALK_WS_KEY');
  static const port = int.fromEnvironment(
    'PEERS_TALK_WS_PORT',
    defaultValue: 443,
  );
  static const auth = String.fromEnvironment(
    'PEERS_TALK_WS_AUTH_PATH',
    defaultValue: ApiEndpoints.peersTalkSocketAuth,
  );
  WebSocket? _socket;
  Timer? _retry;
  bool closed = false;

  /// True while the server pushes changes to this phone.
  bool connected = false;
  Future<void> connect() async {
    if (host.isEmpty || key.isEmpty || !auth.startsWith('/') || closed) return;
    final channel = 'private-peers-talk.sessions.$session';
    final personal = '$channel.user.$user';
    try {
      final socket = await WebSocket.connect(
        Uri(
          scheme: 'wss',
          host: host,
          port: port,
          pathSegments: ['app', key],
          queryParameters: {
            'protocol': '7',
            'client': 'flutter',
            'version': '1.0',
          },
        ).toString(),
      ).timeout(const Duration(seconds: 12));
      if (closed) {
        await socket.close();
        return;
      }
      _socket = socket;
      socket.pingInterval = const Duration(seconds: 30);
      await for (final raw in socket) {
        if (closed) break;
        final event = jsonDecode(raw as String) as Json;
        final name = event['event'];
        if (name == 'pusher:ping') {
          socket.add(jsonEncode({'event': 'pusher:pong', 'data': {}}));
          continue;
        }
        final data = event['data'] is String
            ? jsonDecode(event['data'])
            : event['data'];
        if (data is! Json) continue;
        if (name == 'pusher:connection_established') {
          for (final target in [channel, personal]) {
            final signature = await api.authorize(
              auth,
              data['socket_id'] as String,
              target,
            );
            if (closed) return;
            socket.add(
              jsonEncode({
                'event': 'pusher:subscribe',
                'data': {'auth': signature, 'channel': target},
              }),
            );
          }
        } else if ((event['channel'] == channel &&
                name == 'peers-talk.session.event') ||
            (event['channel'] == personal && name == 'peers-talk.user.event')) {
          if (data['session_id'] != null && data['session_id'] != session) {
            continue;
          }
          receive(data['type'] as String, {
            if (data['payload'] is Json) ...data['payload'] as Json,
            '_sequence': data['sequence'],
          });
        } else if (name == 'pusher_internal:subscription_succeeded') {
          connected = true;
          receive('sync', {});
        }
      }
    } catch (_) {
      /* Polling covers missing or interrupted subscriptions. */
    } finally {
      connected = false;
      unawaited(_socket?.close().then<void>((_) {}));
      if (!closed) _retry = Timer(const Duration(seconds: 15), connect);
    }
  }

  void close() {
    closed = true;
    _retry?.cancel();
    _socket?.close();
  }
}
