import 'dart:convert';

import 'package:pusher_reverb_flutter/pusher_reverb_flutter.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:flutter/foundation.dart';

typedef TypingEventCallback = void Function({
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

  /// Lazily initializes and connects the Reverb client.
  ///
  /// Configuration matches your backend description:
  /// - Reverb speaks Pusher protocol
  /// - Auth endpoint: https://peersunity.com/broadcasting/auth
  /// - Uses Authorization: Bearer <token> for private channels
  Future<ReverbClient?> _ensureConnected() async {
    if (_client != null) return _client;
    if (_isConnecting) return _client;

    _isConnecting = true;
    try {
      // PROD CONFIG: Most production servers proxy Reverb through Nginx on 443.
      // Trying port 443 with TLS first as it's more reliable for mobile networks.
      final client = ReverbClient.instance(
        host: 'peersunity.com',
        port: 443,
        appKey: 'z8hlmhiqxac2alirbdtx',
        useTLS: true,
        authEndpoint: 'https://peersunity.com/broadcasting/auth',
        authorizer: _authorizer,
        onError: (error) {
          debugPrint('[RealtimeService] Internal Error: $error');
          // If we get an internal error, we should stop the client's 
          // internal reconnection loop to prevent unhandled exceptions.
          _client?.disconnect();
          _client = null;
        },
      );

      // Force a timeout to avoid hanging
      await client.connect().timeout(const Duration(seconds: 5));
      
      _client = client;
      return _client;
    } catch (e) {
      debugPrint('[RealtimeService] Connection failed: $e');
      // On failure, ensure we DISCONNECT the client to stop internal 
      // reconnection timers that cause "Unhandled Exception" logs.
      try {
        _client?.disconnect();
      } catch (_) {}
      _client = null;
      return null;
    } finally {
      _isConnecting = false;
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
    return {
      'Authorization': 'Bearer $token',
    };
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

      final callback = (String eventName, dynamic data) {
        try {
          dynamic payload = data;
          if (payload is String) {
            payload = jsonDecode(payload);
          }
          if (payload is! Map<String, dynamic>) return;

          final chatIdValue = (payload['chat_id'] ?? payload['chatId'])?.toString() ?? '';
          final userIdValue = (payload['user_id'] ?? payload['userId'])?.toString() ?? '';
          final rawTyping = payload['is_typing'] ?? payload['isTyping'] ?? payload['typing'];
          final isTyping = rawTyping is bool
              ? rawTyping
              : rawTyping is int
                  ? rawTyping != 0
                  : rawTyping
                          ?.toString()
                          .toLowerCase()
                          .contains('true') ??
                      false;

          if (chatIdValue.isEmpty || userIdValue.isEmpty) return;

          onTyping(
            chatId: chatIdValue,
            userId: userIdValue,
            isTyping: isTyping,
          );
        } catch (_) {
          // Ignore malformed events to keep UI stable.
        }
      };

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

    try {
      await channel.unsubscribe();
    } catch (_) {
      // Ignore
    }
  }
}

