import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/api_service.dart';

class CircleLeadershipChatService {
  final ApiService _apiService = ApiService();

  /// GET /circles/{circle_id}/leadership-chat/members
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
    throw Exception(
      'Failed to fetch leadership members: ${_apiService.extractErrorMessage(response)}',
    );
  }

  /// GET /circles/{circle_id}/leadership-chat/messages
  Future<Map<String, dynamic>> getMessages(
    String circleId, {
    int page = 1,
  }) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/messages?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      
      List items = [];
      Map<String, dynamic> pagination = {};

      if (decoded is List) {
        items = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final data = decoded['data'] ?? decoded;
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          final possibleItems = data['items'] ?? data['data'] ?? data['messages'];
          if (possibleItems is List) {
            items = possibleItems;
          }
          pagination = (data['pagination'] is Map<String, dynamic>) 
              ? data['pagination'] as Map<String, dynamic> 
              : (decoded['pagination'] is Map<String, dynamic> ? decoded['pagination'] as Map<String, dynamic> : {});
        }
      }

      final messages = items
          .whereType<Map<String, dynamic>>()
          .map((m) => CircleChatMessage.fromJson(m))
          .toList();

      return {
        'messages': messages,
        'pagination': pagination,
      };
    }
    throw Exception(
      'Failed to load leadership messages: ${_apiService.extractErrorMessage(response)}',
    );
  }

  /// POST /circles/{circle_id}/leadership-chat/messages
  Future<CircleChatMessage> sendMessage(
    String circleId,
    String text, {
    List<File>? files,
  }) async {
    final uri = _apiService.getUri('/circles/$circleId/leadership-chat/messages');
    final token = await _apiService.getToken();

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    // Add text fields with multiple fallbacks
    final messageBody = text.trim();
    if (messageBody.isNotEmpty) {
      request.fields['message_text'] = messageBody;
      request.fields['message'] = messageBody;
      request.fields['text'] = messageBody;
      request.fields['msg'] = messageBody;
      request.fields['message_body'] = messageBody;
      request.fields['content'] = messageBody;
    }

    // Add files if present
    if (files != null && files.isNotEmpty) {
      final msgType = _determineMessageType(files);

      for (final file in files) {
        final fileName = path.basename(file.path);
        final mimeType = _getMimeType(fileName);

        // Standard files array field
        request.files.add(
          await http.MultipartFile.fromPath(
            'files[]',
            file.path,
            filename: fileName,
            contentType: mimeType != null
                ? http_parser.MediaType.parse(mimeType)
                : null,
          ),
        );

        // Fallbacks for single file uploads
        if (files.length == 1) {
          final specificField = (msgType == 'audio' || msgType == 'voice_note') ? 'audio' : msgType;
          request.files.add(
            await http.MultipartFile.fromPath(
              specificField,
              file.path,
              filename: fileName,
              contentType: mimeType != null
                  ? http_parser.MediaType.parse(mimeType)
                  : null,
            ),
          );

          final genericFields = [
            'file',
            'attachment',
            'media',
            'image',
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
    } else {
      request.fields['message_type'] = 'text';
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseBody = utf8.decode(response.bodyBytes);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(responseBody);
        final data = decoded['data'] ?? decoded;
        final msgJson = data is List ? data.first : data;
        return CircleChatMessage.fromJson(msgJson);
      }
      throw Exception(
        'Failed to send leadership message: ${_apiService.extractErrorMessage(response)}',
      );
    } catch (e) {
      rethrow;
    }
  }

  String _determineMessageType(List<File> files) {
    if (files.isEmpty) return 'text';
    final p = files.first.path.toLowerCase();
    if (p.contains('.m4a') ||
        p.contains('.mp3') ||
        p.contains('.wav') ||
        p.contains('.aac') ||
        p.contains('.opus')) {
      return 'audio';
    }
    if (p.contains('.mp4') || p.contains('.mov') || p.contains('.avi')) return 'video';
    return 'image';
  }

  String? _getMimeType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'm4a': return 'audio/mp4';
      case 'mp3': return 'audio/mpeg';
      case 'wav': return 'audio/wav';
      case 'aac': return 'audio/aac';
      case 'opus': return 'audio/opus';
      case 'jpg':
      case 'jpeg': return 'image/jpeg';
      case 'png': return 'image/png';
      case 'webp': return 'image/webp';
      case 'mp4': return 'video/mp4';
      case 'mov': return 'video/quicktime';
      default: return null;
    }
  }

  /// POST /circles/{circle_id}/leadership-chat/messages/read
  Future<void> markAsRead(String circleId, List<String> messageIds) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/read',
      body: {'message_ids': messageIds},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to mark leadership messages as read: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }

  /// POST /circles/{circle_id}/leadership-chat/messages/{message_id}/delete-for-me
  Future<void> deleteForMe(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-me',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to delete leadership message for me: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }

  /// POST /circles/{circle_id}/leadership-chat/messages/{message_id}/delete-for-everyone
  Future<void> deleteForEveryone(String circleId, String messageId) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/delete-for-everyone',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Failed to delete leadership message for everyone: ${_apiService.extractErrorMessage(response)}',
      );
    }
  }
}
