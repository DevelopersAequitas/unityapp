import 'dart:convert';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/api_service.dart';

class CircleChatService {
  final ApiService _apiService = ApiService();

  /// GET /circles/{circle_id}/chat/messages
  Future<Map<String, dynamic>> getMessages(String circleId, {int page = 1}) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded['data'];
      
      final messages = (data['messages'] as List? ?? [])
          .map((m) => CircleChatMessage.fromJson(m))
          .toList();
          
      return {
        'messages': messages,
        'pagination': data['pagination'],
        'circle': data['circle'],
      };
    }
    throw Exception('Failed to load circle messages: ${_apiService.extractErrorMessage(response)}');
  }

  /// POST /circles/{circle_id}/chat/messages
  Future<CircleChatMessage> sendMessage(String circleId, String text, {String type = 'text'}) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages',
      body: {
        'message_type': type,
        'message_text': text,
      },
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      return CircleChatMessage.fromJson(decoded['data']);
    }
    throw Exception('Failed to send message: ${_apiService.extractErrorMessage(response)}');
  }

  /// POST /circles/{circle_id}/chat/messages/read
  Future<void> markAsRead(String circleId, List<String> messageIds) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/read',
      body: {'message_ids': messageIds},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to mark messages as read: ${_apiService.extractErrorMessage(response)}');
    }
  }

  /// GET /circles/{circle_id}/chat/messages/{message_id}/reads
  Future<CircleChatReadDetail> getReadDetails(String circleId, String messageId) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages/$messageId/reads',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      return CircleChatReadDetail.fromJson(decoded['data']);
    }
    throw Exception('Failed to fetch read details: ${_apiService.extractErrorMessage(response)}');
  }

  /// POST /circles/{circle_id}/chat/messages/{message_id}/delete-for-me
  Future<void> deleteForMe(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete message for me: ${_apiService.extractErrorMessage(response)}');
    }
  }

  /// DELETE /circles/{circle_id}/chat/messages/{message_id}
  Future<void> deleteForEveryone(String circleId, String messageId) async {
    final response = await _apiService.delete(
      '/circles/$circleId/chat/messages/$messageId',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete message for everyone: ${_apiService.extractErrorMessage(response)}');
    }
  }
}
