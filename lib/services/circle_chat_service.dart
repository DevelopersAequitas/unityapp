import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';

class CircleChatService {
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();

  /// GET /circles/{circle_id}/chat/messages
  Future<Map<String, dynamic>> getMessages(
    String circleId, {
    int page = 1,
  }) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(body);
      
      final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;

      List messagesRaw = [];
      Map<String, dynamic> pagination = {};
      Map<String, dynamic> circle = {};

      if (data is List) {
        messagesRaw = data;
      } else if (data is Map<String, dynamic>) {
        final possibleItems = data['items'] ?? data['messages'] ?? data['data'];
        if (possibleItems is List) {
          messagesRaw = possibleItems;
        }
        pagination = (data['pagination'] is Map<String, dynamic>) 
            ? data['pagination'] as Map<String, dynamic> 
            : {};
        circle = (data['circle'] is Map<String, dynamic>)
            ? data['circle'] as Map<String, dynamic>
            : {};
      }

      final messages = messagesRaw
          .whereType<Map<String, dynamic>>()
          .map((m) => CircleChatMessage.fromJson(m))
          .toList();

      return {
        'messages': messages,
        'pagination': pagination,
        'circle': circle,
      };
    }
    throw Exception(
      'Failed to load circle messages: ${_apiService.extractErrorMessage(response)}',
    );
  }

  /// POST /circles/{circle_id}/chat/messages
  Future<CircleChatMessage> sendMessage(
    String circleId,
    String text, {
    String type = 'text',
  }) async {
    try {
      final token = await _authStorage.getToken();
      final uri = Uri.parse(
        '${ApiService.baseUrl}/circles/$circleId/chat/messages',
      );
      final request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.fields['circle_id'] = circleId;
      request.fields['message_type'] = type;
      request.fields['type'] = type;
      request.fields['message_text'] = text;
      request.fields['content'] = text;
      request.fields['message'] = text;
      request.fields['msg'] = text;
      request.fields['message_body'] = text;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final responseBody = utf8.decode(response.bodyBytes);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(responseBody);
        final data = decoded['data'] ?? decoded;
        return CircleChatMessage.fromJson(data is List ? data.first : data);
      }

      final errorMsg = _apiService.extractErrorMessage(response);
      throw Exception(errorMsg);
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  /// POST /circles/{circle_id}/chat/messages with files
  Future<CircleChatMessage> sendCircleMessageWithFiles(
    String circleId,
    String? text,
    List<File> files,
  ) async {
    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    final uri = Uri.parse(
      '${ApiService.baseUrl}/circles/$circleId/chat/messages',
    );
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    final messageBody = text?.trim() ?? '';
    request.fields['circle_id'] = circleId;
    request.fields['message_text'] = messageBody;
    request.fields['content'] = messageBody;
    request.fields['message'] = messageBody;
    request.fields['msg'] = messageBody;
    request.fields['message_body'] = messageBody;

    for (var file in files) {
      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final mimeType = _getMimeType(fileName);

      final multipartFile = await http.MultipartFile.fromPath(
        'files[]',
        file.path,
        filename: fileName,
        contentType: mimeType != null
            ? http_parser.MediaType.parse(mimeType)
            : null,
      );
      request.files.add(multipartFile);

      // Extensive fallbacks for different backend naming conventions (only if single file)
      if (files.length == 1) {
        final msgType = _determineMessageType(files);
        final fieldName = (msgType == 'voice' || msgType == 'audio')
            ? 'audio'
            : msgType;
        request.files.add(
          await http.MultipartFile.fromPath(
            fieldName,
            file.path,
            filename: fileName,
            contentType: mimeType != null
                ? http_parser.MediaType.parse(mimeType)
                : null,
          ),
        );

        // Also generic fallbacks
        final genericFields = [
          'file',
          'attachment',
          'media',
          'voice',
          'voice_note',
        ];
        for (final field in genericFields) {
          request.files.add(
            await http.MultipartFile.fromPath(
              field,
              file.path,
              filename: fileName,
              contentType: mimeType != null
                  ? http_parser.MediaType.parse(mimeType)
                  : null,
            ),
          );
        }
      }
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseBody = utf8.decode(response.bodyBytes);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(responseBody);
        final data = decoded['data'] ?? decoded;
        // Handle if data is a list (some backends return the newly created item in a list)
        final msgJson = data is List ? data.first : data;
        return CircleChatMessage.fromJson(msgJson);
      }
      throw Exception(
        'Failed to send message: ${_apiService.extractErrorMessage(response)}',
      );
    } catch (e) {
      rethrow;
    }
  }

  String _determineMessageType(List<File> files) {
    if (files.isEmpty) return 'text';
    final path = files.first.path.toLowerCase();
    if (path.contains('.m4a') ||
        path.contains('.mp3') ||
        path.contains('.wav') ||
        path.contains('.aac') ||
        path.contains('.opus')) {
      return 'audio';
    }
    if (path.contains('.mp4') ||
        path.contains('.mov') ||
        path.contains('.avi') ||
        path.contains('.webm')) {
      return 'video';
    }
    return 'image';
  }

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
      case 'opus':
        return 'audio/opus';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      default:
        return null;
    }
  }

  /// POST /circles/{circle_id}/chat/messages/read
  Future<void> markAsRead(String circleId, List<String> messageIds) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/read',
      body: {'message_ids': messageIds},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to mark messages as read: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }

  /// GET /circles/{circle_id}/chat/messages/{message_id}/reads
  Future<CircleChatReadDetail> getReadDetails(
    String circleId,
    String messageId,
  ) async {
    final response = await _apiService.get(
      '/circles/$circleId/chat/messages/$messageId/reads',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      return CircleChatReadDetail.fromJson(decoded['data']);
    }
    throw Exception(
      'Failed to fetch read details: ${_apiService.extractErrorMessage(response)}',
    );
  }

  /// POST /circles/{circle_id}/chat/messages/{message_id}/delete-for-me
  Future<void> deleteForMe(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to delete message for me: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }

  /// DELETE /circles/{circle_id}/chat/messages/{message_id}
  Future<void> deleteForEveryone(String circleId, String messageId) async {
    final response = await _apiService.delete(
      '/circles/$circleId/chat/messages/$messageId',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      throw Exception(
        'Failed to delete message for everyone: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }
}
