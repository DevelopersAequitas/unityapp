import 'dart:async';
import 'dart:convert';

import 'package:pusher_reverb_flutter/pusher_reverb_flutter.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:unity/core/constants/app_environment.dart';

typedef TypingEventCallback =
    void Function({
      required String chatId,
      required String userId,
      required bool isTyping,
    });

/// RealtimeService
///
/// Central singleton for connecting to Laravel Reverb using the
/// Pusher protocol. We use this only for chat typing-indicator
/// right now, but it can be reused for other realtime features.
class RealtimeService {
  RealtimeService._internal();
  static final RealtimeService _instance = RealtimeService._internal();
  factory RealtimeService() => _instance;

  ReverbClient? _client;
  bool _isConnecting = false;

  final Map<String, Channel> _chatChannels = {};
  final AuthStorage _authStorage = AuthStorage();

  // -----------------------------------------------------------------------
  // Event Popup real-time stream
  // -----------------------------------------------------------------------

  /// Broadcast stream of raw event-popup payloads arriving from the
  /// public `events` Reverb channel.  Consumers (e.g. MainLayoutScreen)
  /// listen to this and display the bottom sheet when data arrives.
  final StreamController<Map<String, dynamic>> _eventPopupController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get eventPopupStream =>
      _eventPopupController.stream;

  Channel? _eventsChannel;

  /// Lazily initializes and connects the Reverb client.
  ///
  /// Configuration matches your backend description:
  /// - Reverb speaks Pusher protocol
  /// - Auth endpoint: https://peersunity.com/api/broadcasting/auth
  /// - Uses Authorization: Bearer for private channels
  Future<ReverbClient?> _ensureConnected() async {
    if (_client != null) return _client;
    if (_isConnecting) return null;

    _isConnecting = true;

    final domain = AppEnvironment.appDomain;

    final configs = [
      {'host': domain, 'port': 443, 'useTLS': true},
      {'host': domain, 'port': 8080, 'useTLS': false},
      {'host': '10.0.2.2', 'port': 8080, 'useTLS': false},
      {'host': 'localhost', 'port': 8080, 'useTLS': false},
    ];

    for (final config in configs) {
      final host = config['host'] as String;
      final port = config['port'] as int;
      final useTLS = config['useTLS'] as bool;

      debugPrint(
        '[RealtimeService] Attempting connection to $host:$port (useTLS: $useTLS)...',
      );

      final completer = Completer<ReverbClient?>();

      runZonedGuarded(
        () async {
          ReverbClient? client;
          try {
            // ignore: invalid_use_of_visible_for_testing_member
            ReverbClient.resetInstance();

            client = ReverbClient.instance(
              host: host,
              port: port,
              appKey: 'z8hlmhiqxac2alirbdtx',
              useTLS: useTLS,
              authEndpoint: 'https://$domain/api/broadcasting/auth',
              authorizer: _authorizer,
              onError: (error) {
                debugPrint('[RealtimeService] Error on $host:$port: $error');

                // For Auth forbidden, we might just want to ignore it without disconnecting
                // but for 404 (websocket endpoint missing), we MUST disconnect to prevent spam.
                if (error.toString().contains('Authentication forbidden') ||
                    error.toString().contains('403')) {
                  return;
                }

                try {
                  final c = _client ?? client;
                  _client = null;
                  _chatChannels.clear();
                  if (c != null) {
                    runZonedGuarded(
                      () {
                        c.disconnect();
                      },
                      (e, s) {
                        debugPrint(
                          '[RealtimeService] Suppressed async error during disconnect: $e',
                        );
                      },
                    );
                  }

                  if (!completer.isCompleted) {
                    completer.complete(null);
                  }
                } catch (_) {}
              },
            );

            await client.connect().timeout(const Duration(seconds: 4));

            if (!completer.isCompleted) {
              completer.complete(client);
            }
          } catch (e) {
            debugPrint(
              '[RealtimeService] Connection failed on $host:$port: $e',
            );
            try {
              client?.disconnect();
            } catch (_) {}
            if (!completer.isCompleted) {
              completer.complete(null);
            }
          }
        },
        (error, stack) {
          debugPrint(
            '[RealtimeService] Caught zone connection error for $host:$port: $error',
          );
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
      );

      final client = await completer.future;
      if (client != null) {
        debugPrint('[RealtimeService] Successfully connected to $host:$port');
        _client = client;
        _isConnecting = false;
        return _client;
      }
    }

    debugPrint('[RealtimeService] All connection attempts failed.');
    _client = null;
    _isConnecting = false;
    return null;
  }

  /// Initializes the realtime service: ensures connection and subscribes to event popups.
  Future<void> init() async {
    final client = await _ensureConnected();
    if (client == null) return;
    await subscribeToEventPopups();
  }

  /// Subscribes to the public `events` channel for real‑time event pop‑ups.
  ///
  /// Incoming payloads are forwarded to `_eventPopupController` so UI code can
  /// listen via `eventPopupStream`.
  Future<void> subscribeToEventPopups() async {
    final client = await _ensureConnected();
    if (client == null) return;

    // Prevent double‑subscription.
    if (_eventsChannel != null) return;

    try {
      // Public channel – no auth required.
      final channel = client.subscribeToChannel('events');
      _eventsChannel = channel;

      // Bind to the event name used by the backend.
      channel.bind('event.popup', (String eventName, dynamic data) {
        try {
          // Normalise payload to Map<String, dynamic>.
          Map<String, dynamic> payload;
          if (data is String) {
            payload = jsonDecode(data) as Map<String, dynamic>;
          } else if (data is Map<String, dynamic>) {
            payload = data;
          } else {
            return;
          }
          // Emit to the broadcast stream.
          _eventPopupController.add(payload);
        } catch (e) {
          debugPrint('[RealtimeService] Event popup parse error: $e');
        }
      });
    } catch (e) {
      debugPrint('[RealtimeService] subscribeToEventPopups error: $e');
    }
  }

  /// Authorizer used by private channels. Sends the same Bearer token
  /// that your HTTP APIs use.
  Future<Map<String, String>> _authorizer(
    String channelName,
    String socketId,
  ) async {
    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) {
      return {};
    }
    return {'Authorization': 'Bearer $token', 'Accept': 'application/json'};
  }

  /// Subscribes to the private chat channel for typing events.
  ///
  /// Backend:
  /// - Event: chat.typing
  /// - Channel (server): chat.{chatId} via PrivateChannel
  /// - Channel (client): private-chat.{chatId}
  Future<void> subscribeToTyping({
    required String chatId,
    required TypingEventCallback onTyping,
  }) async {
    final client = await _ensureConnected();
    if (client == null) return;

    if (_chatChannels.containsKey(chatId)) {
      // Already subscribed.
      return;
    }

    try {
      final channelName = 'private-chat.$chatId';
      // Private channel via Laravel Reverb (Pusher protocol). The
      // "private-" prefix plus authorizer/authEndpoint handles auth.
      final channel = client.subscribeToPrivateChannel(channelName);
      _chatChannels[chatId] = channel;

      Null callback(String eventName, dynamic data) {
        try {
          dynamic payload = data;
          if (payload is String) {
            payload = jsonDecode(payload);
          }
          if (payload is! Map<String, dynamic>) return;

          final chatIdValue =
              (payload['chat_id'] ?? payload['chatId'])?.toString() ?? '';
          final userIdValue =
              (payload['user_id'] ?? payload['userId'])?.toString() ?? '';
          final rawTyping =
              payload['is_typing'] ?? payload['isTyping'] ?? payload['typing'];
          final isTyping = rawTyping is bool
              ? rawTyping
              : rawTyping is int
              ? rawTyping != 0
              : rawTyping?.toString().toLowerCase().contains('true') ?? false;

          if (chatIdValue.isEmpty || userIdValue.isEmpty) return;

          onTyping(
            chatId: chatIdValue,
            userId: userIdValue,
            isTyping: isTyping,
          );
        } catch (_) {
          // Ignore malformed events to keep UI stable.
        }
      }

      channel.bind('chat.typing', callback);
      channel.bind('typing', callback);
    } catch (_) {
      // Ignore subscription errors; chat still works without typing.
    }
  }

  /// Unsubscribes from the typing channel for this chat.
  Future<void> unsubscribeFromChat(String chatId) async {
    final channel = _chatChannels.remove(chatId);
    if (channel == null) return;

    // If the client has been disconnected (e.g. due to WebSocket error),
    // the channel is already dead — skip unsubscribe to avoid native crashes.
    if (_client == null) return;

    try {
      await channel.unsubscribe();
    } catch (e) {
      debugPrint('[RealtimeService] Unsubscribe error (ignored): $e');
    }
  }
}
