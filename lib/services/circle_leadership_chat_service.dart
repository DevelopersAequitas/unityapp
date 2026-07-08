import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/api_service.dart';

class CircleLeadershipChatService {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> getLeadershipMembers(String circleId) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/members',
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      return data is Map<String, dynamic> ? data : {};
    }
    throw Exception('Failed to load leadership members: ${_apiService.extractErrorMessage(response)}');
  }

  Future<Map<String, dynamic>> getMessages(String circleId, {int page = 1}) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/messages?page=$page&per_page=100',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      List messagesRaw = [];
      if (data is List) {
        messagesRaw = data;
      } else if (data is Map<String, dynamic>) {
        messagesRaw = data['items'] ?? data['messages'] ?? data['data'] ?? [];
      }
      final messages = messagesRaw.whereType<Map<String, dynamic>>().map(CircleChatMessage.fromJson).toList();
      return {
        'messages': messages,
        'pagination': data is Map<String, dynamic> ? (data['pagination'] ?? {}) : {},
      };
    }
    throw Exception('Failed to load leadership messages: ${_apiService.extractErrorMessage(response)}');
  }

  Future<CircleChatMessage> sendMessage(String circleId, String text, {List<File>? files}) async {
    final token = await _apiService.getToken();
    final uri = Uri.parse('${ApiService.baseUrl}/circles/$circleId/leadership-chat/messages');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    final messageBody = text.trim();
    request.fields['content'] = messageBody;
    request.fields['message_text'] = messageBody;
    request.fields['message'] = messageBody;

    if (files != null && files.isNotEmpty) {
      for (var file in files) {
        final fileName = file.path.split('/').last.split('\\').last;
        request.files.add(
          await http.MultipartFile.fromPath(
            'files[]',
            file.path,
            filename: fileName,
          ),
        );
      }
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final data = decoded['data'] ?? decoded;
      return CircleChatMessage.fromJson(data is List ? data.first : data);
    }
    throw Exception('Failed to send leadership message: ${_apiService.extractErrorMessage(response)}');
  }

  Future<void> markAsRead(String circleId, List<String> messageIds) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/read',
      body: {'message_ids': messageIds},
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to mark leadership read: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> deleteForMe(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete for me: ${_apiService.extractErrorMessage(response)}');
    }
  }

  Future<void> deleteForEveryone(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-everyone',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete for everyone: ${_apiService.extractErrorMessage(response)}');
    }
  }
}
