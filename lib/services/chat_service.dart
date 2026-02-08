import 'dart:convert';

import 'package:unity/models/chat_models.dart';
import 'package:unity/services/api_service.dart';

/// ChatService - wraps PeersUnity chat endpoints.
///
/// All endpoints are authenticated and reuse the shared ApiService so the
/// Authorization header is injected automatically.
class ChatService {
  final ApiService _apiService = ApiService();

  /// Fetch list of chats/conversations.
  ///
  /// GET /chats
  Future<List<Chat>> getChats({int page = 1, int perPage = 50}) async {
    final response = await _apiService.get(
      '/chats?page=$page&per_page=$perPage',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      dynamic container = data;
      if (container is Map<String, dynamic> && container['data'] != null) {
        container = container['data'];
      }
      final items = (container is Map<String, dynamic>)
          ? container['items'] as List<dynamic>? ?? const []
          : const [];

      return items
          .whereType<Map<String, dynamic>>()
          .map(Chat.fromJson)
          .toList();
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load chats: $msg');
  }

  /// Create (or fetch existing) one-to-one chat with another user.
  ///
  /// POST /chats
  /// body: { "user_id": "<other user id>" }
  Future<Chat> createOrGetChatWithUser(String otherUserId) async {
    final response = await _apiService.post(
      '/chats',
      body: {
        'user_id': otherUserId,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      Map<String, dynamic>? chatJson;
      if (data is Map<String, dynamic>) {
        chatJson = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data['chat'] is Map<String, dynamic>
                ? data['chat'] as Map<String, dynamic>
                : data.containsKey('id')
                    ? data
                    : null;
      }
      if (chatJson != null) {
        return Chat.fromJson(chatJson);
      }
      throw Exception('Invalid chat response format');
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to create chat: $msg');
  }

  /// Fetch messages for a chat.
  ///
  /// GET /chats/{chatId}/messages
  Future<List<ChatMessage>> getMessages(String chatId,
      {int page = 1, int perPage = 50}) async {
    final response = await _apiService.get(
      '/chats/$chatId/messages?page=$page&per_page=$perPage',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      dynamic container = data;
      if (container is Map<String, dynamic> && container['data'] != null) {
        container = container['data'];
      }
      final items = (container is Map<String, dynamic>)
          ? container['items'] as List<dynamic>? ?? const []
          : const [];

      return items
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load messages: $msg');
  }

  /// Send a message in a chat.
  ///
  /// POST /chats/{chatId}/messages
  Future<ChatMessage> sendMessage(String chatId, String content) async {
    final response = await _apiService.post(
      '/chats/$chatId/messages',
      body: {
        'content': content,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
      if (msgJson is Map<String, dynamic>) {
        return ChatMessage.fromJson(msgJson);
      }
      throw Exception('Invalid send message response format');
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to send message: $msg');
  }

  /// Mark all messages in a chat as read.
  ///
  /// POST /chats/{chatId}/mark-read
  Future<void> markChatRead(String chatId) async {
    final response = await _apiService.post(
      '/chats/$chatId/mark-read',
      requiresAuth: true,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to mark chat as read: $msg');
    }
  }
}

