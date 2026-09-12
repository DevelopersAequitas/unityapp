import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/api_service.dart';

class CircleChatService {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> getMessages(String circleId, {int page = 1}) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages?page=$page&per_page=100',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      List messagesRaw = [];
      if (data is List) {
        messagesRaw = data;
      } else if (data is Map) {
        messagesRaw = data['items'] ?? data['messages'] ?? data['data'] ?? [];
      }
      if (messagesRaw.isEmpty && decoded is Map && decoded['messages'] is List) {
        messagesRaw = decoded['messages'];
      }
      final List<CircleChatMessage> messages = [];
      for (final item in messagesRaw) {
        if (item is Map) {
          try {
            messages.add(CircleChatMessage.fromJson(Map<String, dynamic>.from(item)));
          } catch (e) {
            // Skip corrupted message without breaking entire chat
          }
        }
      }
      return {
        'messages': messages,
        'pagination': data is Map<String, dynamic> ? (data['pagination'] ?? {}) : {},
      };
    }
    throw Exception('Failed to load circle messages: ${_apiService.extractErrorMessage(response)}');
  }

  Future<CircleChatMessage> sendMessage(String circleId, String text) async {
    final msg = text.trim();
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages',
      body: {
        'circle_id': circleId,
        'message_type': 'text',
        'type': 'text',
        'content': msg,
        'message_text': msg,
        'message': msg,
        'msg': msg,
        'message_body': msg,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      return CircleChatMessage.fromJson(data is List ? data.first : data);
    }
    throw Exception('Failed to send circle message: ${_apiService.extractErrorMessage(response)}');
  }

  Future<CircleChatMessage> sendCircleMessageWithFiles(String circleId, String? text, List<File> files) async {
    final token = await _apiService.getToken();
    final uri = Uri.parse('${ApiService.baseUrl}/circles/$circleId/chat/messages');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    final messageBody = text?.trim() ?? '';
    request.fields['circle_id'] = circleId;
    request.fields['content'] = messageBody;
    request.fields['message_text'] = messageBody;
    request.fields['message'] = messageBody;
    request.fields['msg'] = messageBody;
    request.fields['message_body'] = messageBody;

    String detectedType = 'file';
    for (var file in files) {
      final fileName = file.path.split('/').last.split('\\').last;
      final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
      String? mimeType;
      if (['mp4', 'mov', 'avi', 'mkv', '3gp', 'webm', 'flv'].contains(ext)) {
        mimeType = ext == 'mov' ? 'video/quicktime' : 'video/$ext';
        detectedType = 'video';
      } else if (['jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'].contains(ext)) {
        mimeType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
        detectedType = 'image';
      } else if (['mp3', 'wav', 'aac', 'm4a', 'opus', 'ogg'].contains(ext)) {
        mimeType = 'audio/$ext';
        detectedType = 'voice';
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

      if (files.length == 1) {
        final fallbackFields = ['file', 'video', 'media', 'attachment'];
        for (final field in fallbackFields) {
          request.files.add(
            await http.MultipartFile.fromPath(
              field,
              file.path,
              filename: fileName,
              contentType: mediaType,
            ),
          );
        }
      }
    }

    request.fields['message_type'] = detectedType;
    request.fields['type'] = detectedType;

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      return CircleChatMessage.fromJson(data is List ? data.first : data);
    }
    throw Exception('Status ${response.statusCode}: ${_apiService.extractErrorMessage(response)}');
  }

  Future<void> markAsRead(String circleId, List<String> messageIds) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/read',
      body: {'message_ids': messageIds},
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to mark read: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> deleteForMe(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete for me: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> deleteForEveryone(String circleId, String messageId) async {
    final response = await _apiService.delete(
      '/circles/$circleId/chat/messages/$messageId',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      throw Exception('Failed to delete for everyone: ${_apiService.extractErrorMessage(response)}');
    }
  }
}
