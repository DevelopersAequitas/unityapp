import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:http_parser/http_parser.dart';

/// ChatService - wraps PeersUnity chat endpoints.
///
/// All endpoints are authenticated and reuse the shared ApiService so the
/// Authorization header is injected automatically.
class ChatService {
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();

  /// Local overrides for unread counts to keep the UI consistent even when
  /// the backend unread counters lag behind (for example, when all messages
  /// in a chat are deleted for this user, but the API still reports an
  /// unread_count > 0 for that conversation).
  ///
  /// Key: chatId, Value: unreadCount override.
  static final Map<String, int> _localUnreadOverrides = {};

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

      // Support both pagination shapes:
      // - { data: { items: [ ... ] } }
      // - { data: { current_page: 1, data: [ ... ] } }
      // - or a bare list [ ... ]
      List<dynamic> items;
      if (container is List) {
        items = container;
      } else if (container is Map<String, dynamic>) {
        items =
            (container['items'] as List<dynamic>?) ??
            (container['data'] as List<dynamic>?) ??
            const [];
      } else {
        items = const [];
      }

      final chats = items
          .whereType<Map<String, dynamic>>()
          .map(Chat.fromJson)
          .toList();

      // Apply any local unread-count overrides so that if we have already
      // confirmed on this device that a conversation has no visible
      // messages (or has been marked read), the badges on the home screen
      // and chat list do not keep showing stale unread bubbles.
      for (var i = 0; i < chats.length; i++) {
        final chat = chats[i];
        final override = _localUnreadOverrides[chat.id];
        if (override != null && override != chat.unreadCount) {
          chats[i] = Chat(
            id: chat.id,
            user1Id: chat.user1Id,
            user2Id: chat.user2Id,
            createdAt: chat.createdAt,
            updatedAt: chat.updatedAt,
            lastMessageAt: chat.lastMessageAt,
            otherUser: chat.otherUser,
            lastMessage: chat.lastMessage,
            unreadCount: override,
          );
        }
      }

      // Sort like WhatsApp: most recent conversation at the top.
      chats.sort((a, b) {
        final aTime = a.lastMessageAt ?? a.updatedAt;
        final bTime = b.lastMessageAt ?? b.updatedAt;
        return bTime.compareTo(aTime);
      });

      return chats;
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load chats: $msg');
  }

  /// Create (or fetch existing) one-to-one chat with another user.
  ///
  /// POST /chats
  /// body: { "user_id": "other user id" }
  Future<Chat> createOrGetChatWithUser(String otherUserId) async {
    final response = await _apiService.post(
      '/chats',
      body: {'user_id': otherUserId},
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
  Future<List<ChatMessage>> getMessages(
    String chatId, {
    int page = 1,
    int perPage = 50,
  }) async {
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

      // Your API returns:
      // {
      //   "success": true,
      //   "data": {
      //     "current_page": 1,
      //     "data": [ ... messages ... ]
      //   }
      // }
      // Handle that as well as older "items" or bare-list formats.
      List<dynamic> items;
      if (container is List) {
        items = container;
      } else if (container is Map<String, dynamic>) {
        items =
            (container['items'] as List<dynamic>?) ??
            (container['data'] as List<dynamic>?) ??
            const [];
      } else {
        items = const [];
      }

      return items
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load messages: $msg');
  }

  /// Send a message in a chat (text only).
  ///
  /// POST /chats/{chatId}/messages
  Future<ChatMessage> sendMessage(String chatId, String content) async {
    final response = await _apiService.post(
      '/chats/$chatId/messages',
      body: {'content': content},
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

  /// Send a message with optional attachments (images/videos/files).
  ///
  /// POST /chats/{chatId}/messages (multipart/form-data)
  /// - content: optional text message
  /// - files[]: array of files to attach
  Future<ChatMessage> sendMessageWithAttachments(
    String chatId, {
    String? content,
    List<File>? files,
  }) async {
    // If no files, use the simple text-only method
    if (files == null || files.isEmpty) {
      if (content == null || content.trim().isEmpty) {
        throw Exception('Message must have content or attachments');
      }
      return sendMessage(chatId, content);
    }

    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    final uri = Uri.parse('${ApiService.baseUrl}/chats/$chatId/messages');
    final request = http.MultipartRequest('POST', uri);

    // Add authorization header
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    // Add content if provided
    if (content != null && content.trim().isNotEmpty) {
      request.fields['content'] = content.trim();
    }

    // Add files
    for (int i = 0; i < files.length; i++) {
      final file = files[i];
      final fileName = file.path.split('/').last.split('\\').last;
      final mimeType = _getMimeType(fileName);

      request.files.add(
        await http.MultipartFile.fromPath(
          'files[]',
          file.path,
          filename: fileName,
          contentType: mimeType != null ? MediaType.parse(mimeType) : null,
        ),
      );
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
        if (msgJson is Map<String, dynamic>) {
          return ChatMessage.fromJson(msgJson);
        }
        throw Exception('Invalid send message response format');
      }

      final errorBody = jsonDecode(response.body);
      final errorMsg = errorBody['message'] ?? 'Failed to send message';
      throw Exception(errorMsg);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to send message: $e');
    }
  }

  /// Get MIME type from file extension
  String? _getMimeType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'm4a':
        return 'audio/mp4';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'webm':
        return 'video/webm';
      case 'pdf':
        return 'application/pdf';
      default:
        return null;
    }
  }

  /// Get the full URL for an attachment
  String getAttachmentUrl(String relativeUrl) {
    if (relativeUrl.startsWith('http')) {
      if (relativeUrl.startsWith('http://peersunity.com')) {
        return relativeUrl.replaceFirst('http://', 'https://');
      }
      return relativeUrl;
    }
    // Base URL without /api/v1 suffix for file URLs
    const fileBaseUrl = 'https://peersunity.com';
    if (!relativeUrl.startsWith('/')) {
      return '$fileBaseUrl/$relativeUrl';
    }
    return '$fileBaseUrl$relativeUrl';
  }

  /// Get auth token for authenticated requests (used for file downloads)
  Future<String?> getAuthToken() async {
    return await _authStorage.getToken();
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

    // When marking a chat as read succeeds, also update the local override
    // so that badge counts on Home and Chat List screens stop showing the
    // old unread number immediately, even if the backend still reports
    // a stale unread_count for this conversation.
    _localUnreadOverrides[chatId] = 0;
  }

  /// Typing indicator: start typing in a chat.
  ///
  /// POST /chats/{chatId}/typing/start
  Future<void> startTyping(String chatId) async {
    try {
      final response = await _apiService.post(
        '/chats/$chatId/typing/start',
        requiresAuth: true,
      );

      // Best-effort only
      if (response.statusCode != 200 && response.statusCode != 201) {
        // Ignore non‑success
      }
    } catch (_) {
      // Ignore errors here
    }
  }

  /// Typing indicator: stop typing in a chat.
  ///
  /// POST /chats/{chatId}/typing/stop
  Future<void> stopTyping(String chatId) async {
    try {
      final response = await _apiService.post(
        '/chats/$chatId/typing/stop',
        requiresAuth: true,
      );

      // Best-effort only
      if (response.statusCode != 200 && response.statusCode != 201) {
        // Ignore non‑success
      }
    } catch (_) {
      // Ignore errors here
    }
  }

  /// Delete a message only for the current user (removes from your view).
  ///
  /// Try POST first since custom actions are POST, fallback to DELETE.
  Future<void> deleteMessageForMe(String messageId) async {
    var response = await _apiService.post(
      '/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );

    if (response.statusCode == 405) {
      response = await _apiService.delete(
        '/messages/$messageId/delete-for-me',
        requiresAuth: true,
      );
    }

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to delete message for you: $msg');
    }
  }

  /// Delete a message for everyone in the chat (like WhatsApp "Delete for everyone").
  ///
  /// Try POST first since custom actions are POST, fallback to DELETE.
  Future<void> deleteMessageForEveryone(String messageId) async {
    var response = await _apiService.post(
      '/messages/$messageId/delete-for-everyone',
      requiresAuth: true,
    );

    if (response.statusCode == 405) {
      response = await _apiService.delete(
        '/messages/$messageId/delete-for-everyone',
        requiresAuth: true,
      );
    }

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to delete message for everyone: $msg');
    }
  }

  /// Fetch circle messages.
  ///
  /// GET /circles/{circleId}/chat/messages
  Future<List<ChatMessage>> getCircleMessages(
    String circleId, {
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages?page=$page&per_page=$perPage',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      dynamic container = data;
      if (container is Map<String, dynamic> && container['data'] != null) {
        container = container['data'];
      }

      List<dynamic> items;
      if (container is List) {
        items = container;
      } else if (container is Map<String, dynamic>) {
        items =
            (container['messages'] as List<dynamic>?) ??
            (container['items'] as List<dynamic>?) ??
            (container['data'] as List<dynamic>?) ??
            const [];
      } else {
        items = const [];
      }

      return items
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load circle messages: $msg');
  }

  /// Send a message in a circle (text only).
  ///
  /// POST /circles/{circleId}/chat/messages
  Future<ChatMessage> sendCircleMessage(String circleId, String content) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages',
      body: {
        'content': content,
        'message_text': content,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
      if (msgJson is Map<String, dynamic>) {
        return ChatMessage.fromJson(msgJson);
      }
      throw Exception('Invalid send circle message response format');
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to send circle message: $msg');
  }

  /// Send a circle message with optional attachments (images/videos/files).
  ///
  /// POST /circles/{circleId}/chat/messages (multipart/form-data)
  /// - message_text: optional text message
  /// - attachment: single file to attach
  Future<ChatMessage> sendCircleMessageWithAttachments(
    String circleId, {
    String? content,
    List<File>? files,
  }) async {
    // If no files, use the simple text-only method
    if (files == null || files.isEmpty) {
      if (content == null || content.trim().isEmpty) {
        throw Exception('Circle message must have content or attachments');
      }
      return sendCircleMessage(circleId, content);
    }

    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    final uri = Uri.parse('${ApiService.baseUrl}/circles/$circleId/chat/messages');
    final request = http.MultipartRequest('POST', uri);

    // Add authorization header
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    // Add content/message_text if provided
    if (content != null && content.trim().isNotEmpty) {
      request.fields['content'] = content.trim();
      request.fields['message_text'] = content.trim();
    }

    // Add file under 'attachment' key as required by the API
    final file = files.first;
    final fileName = file.path.split('/').last.split('\\').last;
    final mimeType = _getMimeType(fileName);

    request.files.add(
      await http.MultipartFile.fromPath(
        'attachment',
        file.path,
        filename: fileName,
        contentType: mimeType != null ? MediaType.parse(mimeType) : null,
      ),
    );

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
        if (msgJson is Map<String, dynamic>) {
          return ChatMessage.fromJson(msgJson);
        }
        throw Exception('Invalid send circle message response format');
      }

      final errorBody = jsonDecode(response.body);
      final errorMsg = errorBody['message'] ?? 'Failed to send circle message';
      throw Exception(errorMsg);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to send circle message: $e');
    }
  }

  /// Delete a circle message.
  ///
  /// DELETE /circles/{circleId}/chat/messages/{messageId}
  Future<void> deleteCircleMessage(String circleId, String messageId) async {
    final response = await _apiService.delete(
      '/circles/$circleId/chat/messages/$messageId',
      requiresAuth: true,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to delete circle message: $msg');
    }
  }

  /// Fetch circle leadership messages.
  ///
  /// GET /circles/{circleId}/leadership-chat/messages
  Future<List<ChatMessage>> getCircleLeadershipMessages(
    String circleId, {
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/messages?page=$page&per_page=$perPage',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      dynamic container = data;
      if (container is Map<String, dynamic> && container['data'] != null) {
        container = container['data'];
      }

      List<dynamic> items;
      if (container is List) {
        items = container;
      } else if (container is Map<String, dynamic>) {
        items =
            (container['messages'] as List<dynamic>?) ??
            (container['items'] as List<dynamic>?) ??
            (container['data'] as List<dynamic>?) ??
            const [];
      } else {
        items = const [];
      }

      return items
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to load leadership circle messages: $msg');
  }

  /// Send a message in a circle leadership chat (text only).
  ///
  /// POST /circles/{circleId}/leadership-chat/messages
  Future<ChatMessage> sendCircleLeadershipMessage(String circleId, String content) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages',
      body: {
        'content': content,
        'message_text': content,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
      if (msgJson is Map<String, dynamic>) {
        return ChatMessage.fromJson(msgJson);
      }
      throw Exception('Invalid send circle leadership message response format');
    }

    final msg = _apiService.extractErrorMessage(response);
    throw Exception('Failed to send circle leadership message: $msg');
  }

  /// Send a circle leadership message with optional attachments (images/videos/files).
  ///
  /// POST /circles/{circleId}/leadership-chat/messages (multipart/form-data)
  /// - message_text: optional text message
  /// - attachment: single file to attach
  Future<ChatMessage> sendCircleLeadershipMessageWithAttachments(
    String circleId, {
    String? content,
    List<File>? files,
  }) async {
    // If no files, use the simple text-only method
    if (files == null || files.isEmpty) {
      if (content == null || content.trim().isEmpty) {
        throw Exception('Circle leadership message must have content or attachments');
      }
      return sendCircleLeadershipMessage(circleId, content);
    }

    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    final uri = Uri.parse('${ApiService.baseUrl}/circles/$circleId/leadership-chat/messages');
    final request = http.MultipartRequest('POST', uri);

    // Add authorization header
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    // Add content/message_text if provided
    if (content != null && content.trim().isNotEmpty) {
      request.fields['content'] = content.trim();
      request.fields['message_text'] = content.trim();
    }

    // Add file under 'attachment' key as required by the API
    final file = files.first;
    final fileName = file.path.split('/').last.split('\\').last;
    final mimeType = _getMimeType(fileName);

    request.files.add(
      await http.MultipartFile.fromPath(
        'attachment',
        file.path,
        filename: fileName,
        contentType: mimeType != null ? MediaType.parse(mimeType) : null,
      ),
    );

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final msgJson = (data is Map<String, dynamic>) ? data['data'] : null;
        if (msgJson is Map<String, dynamic>) {
          return ChatMessage.fromJson(msgJson);
        }
        throw Exception('Invalid send circle leadership message response format');
      }

      final errorBody = jsonDecode(response.body);
      final errorMsg = errorBody['message'] ?? 'Failed to send circle leadership message';
      throw Exception(errorMsg);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to send circle leadership message: $e');
    }
  }

  /// Delete a circle leadership message for me.
  ///
  /// POST/DELETE /circles/{circleId}/leadership-chat/messages/{messageId}/delete-for-me
  Future<void> deleteCircleLeadershipMessageForMe(String circleId, String messageId) async {
    var response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );

    if (response.statusCode == 405) {
      response = await _apiService.delete(
        '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-me',
        requiresAuth: true,
      );
    }

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to delete circle leadership message for you: $msg');
    }
  }

  /// Delete a circle leadership message for everyone.
  ///
  /// POST/DELETE /circles/{circleId}/leadership-chat/messages/{messageId}/delete-for-everyone
  Future<void> deleteCircleLeadershipMessageForEveryone(String circleId, String messageId) async {
    var response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-everyone',
      requiresAuth: true,
    );

    if (response.statusCode == 405) {
      response = await _apiService.delete(
        '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-everyone',
        requiresAuth: true,
      );
    }

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      final msg = _apiService.extractErrorMessage(response);
      throw Exception('Failed to delete circle leadership message for everyone: $msg');
    }
  }
}


