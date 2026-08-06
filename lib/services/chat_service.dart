import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/app_environment.dart';

class ChatService {
  final ApiService _apiService = ApiService();

  Future<List<Chat>> getChats({int page = 1, int perPage = 100}) async {
    final response = await _apiService.get(
      '/chats?page=$page&per_page=$perPage',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));

      // DEBUG: Print raw other_user fields for each chat
      final rawData = decoded['data'] ?? decoded;
      if (rawData is List) {
        for (final item in rawData) {
          if (item is Map<String, dynamic>) {
            final otherUser = item['other_user'];
            debugPrint('=== CHAT other_user fields ===');
            debugPrint('  other_user: $otherUser');
          }
        }
      }

      final data = decoded['data'] ?? decoded;
      List items = [];
      if (data is List) {
        items = data;
      } else if (data is Map<String, dynamic>) {
        items = data['items'] ?? data['data'] ?? [];
      }
      return items.whereType<Map<String, dynamic>>().map(Chat.fromJson).toList();
    }
    throw Exception('Failed to load chats: ${_apiService.extractErrorMessage(response)}');
  }

  Future<Chat> createOrGetChatWithUser(String otherUserId) async {
    try {
      final response = await _apiService.post(
        '/chats',
        body: {'user_id': otherUserId},
        requiresAuth: true,
      );

      // 200/201 = created, 409 = already exists — all mean we have a chat
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 409) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final chatJson = decoded['data'] ?? decoded['chat'] ?? decoded;
        if (chatJson is Map<String, dynamic> && chatJson.containsKey('id')) {
          return Chat.fromJson(chatJson);
        }
      }
    } catch (_) {
      // Ignore first error and try to recover by fetching existing chats
    }

    // Fallback: fetch existing chats and find the one with this user
    try {
      final chats = await getChats();
      final existingChat = chats.firstWhere(
        (c) =>
            c.otherUser?.id == otherUserId ||
            c.user1Id == otherUserId ||
            c.user2Id == otherUserId,
      );
      return existingChat;
    } catch (_) {
      // Final attempt: POST one more time
      final response = await _apiService.post(
        '/chats',
        body: {'user_id': otherUserId},
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final chatJson = decoded['data'] ?? decoded['chat'] ?? decoded;
        return Chat.fromJson(chatJson);
      }
      throw Exception(
        'Failed to start chat: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }

  Future<List<ChatMessage>> getMessages(String chatId) async {
    final response = await _apiService.get(
      '/chats/$chatId/messages?per_page=100',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      List items = [];
      if (data is List) {
        items = data;
      } else if (data is Map<String, dynamic>) {
        items = data['items'] ?? data['data'] ?? [];
      }
      return items.whereType<Map<String, dynamic>>().map(ChatMessage.fromJson).toList();
    }
    throw Exception('Failed to load messages: ${_apiService.extractErrorMessage(response)}');
  }

  Future<ChatMessage> sendMessage(String chatId, String content) async {
    final response = await _apiService.post(
      '/chats/$chatId/messages',
      body: {'content': content},
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final msgJson = decoded['data'] ?? decoded;
      return ChatMessage.fromJson(msgJson);
    }
    throw Exception('Failed to send message: ${_apiService.extractErrorMessage(response)}');
  }

  Future<ChatMessage> sendMessageWithAttachments(String chatId, {String? content, List<File>? files}) async {
    if (files == null || files.isEmpty) {
      return sendMessage(chatId, content ?? '');
    }

    final token = await _apiService.getToken();
    final uri = Uri.parse('${ApiService.baseUrl}/chats/$chatId/messages');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    final textContent = (content != null && content.trim().isNotEmpty) ? content.trim() : '';
    request.fields['content'] = textContent;
    request.fields['message'] = textContent;
    request.fields['message_text'] = textContent;

    for (var file in files) {
      final fileName = file.path.split('/').last.split('\\').last;
      final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
      String? mimeType;
      if (['mp4', 'mov', 'avi', 'mkv', '3gp', 'webm', 'flv'].contains(ext)) {
        mimeType = ext == 'mov' ? 'video/quicktime' : 'video/$ext';
      } else if (['jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'].contains(ext)) {
        mimeType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
      } else if (['mp3', 'wav', 'aac', 'm4a', 'opus', 'ogg'].contains(ext)) {
        mimeType = 'audio/$ext';
      }

      final mediaType = mimeType != null ? http.MediaType.parse(mimeType) : null;

      request.files.add(
        await http.MultipartFile.fromPath(
          'files[]',
          file.path,
          filename: fileName,
          contentType: mediaType,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final msgJson = decoded['data'] ?? decoded;
      return ChatMessage.fromJson(msgJson);
    }
    throw Exception('Status ${response.statusCode}: ${_apiService.extractErrorMessage(response)}');
  }

  Future<void> markChatRead(String chatId) async {
    final response = await _apiService.post(
      '/chats/$chatId/mark-read',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      throw Exception('Failed to mark read: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> startTyping(String chatId) async {
    await _apiService.post('/chats/$chatId/typing/start', requiresAuth: true);
  }

  Future<void> stopTyping(String chatId) async {
    await _apiService.post('/chats/$chatId/typing/stop', requiresAuth: true);
  }

  Future<void> deleteMessageForMe(String messageId) async {
    final response = await _apiService.post(
      '/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete for me: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> deleteMessageForEveryone(String messageId) async {
    final response = await _apiService.post(
      '/messages/$messageId/delete-for-everyone',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete for everyone: ${_apiService.extractErrorMessage(response)}');
    }
  }

  String getAttachmentUrl(String relativeUrl) {
    String url = relativeUrl;
    final uri = Uri.parse(ApiService.baseUrl);
    final fileBaseUrl = '${uri.scheme}://${uri.authority}';
    final currentDomain = AppEnvironment.appDomain;

    if (url.startsWith('http://$currentDomain') || url.startsWith('https://$currentDomain')) {
      if (!uri.authority.contains('dev')) return url; // Let it be if we are on prod
      url = url.replaceFirst(RegExp('https?://$currentDomain'), fileBaseUrl);
    }

    if (url.startsWith('http')) return url;
    return url.startsWith('/') ? '$fileBaseUrl$url' : '$fileBaseUrl/$url';
  }
}
