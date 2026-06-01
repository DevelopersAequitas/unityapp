import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:unity/services/api_service.dart';
import 'package:unity/features/leadership_chat/data/models/leadership_message_model.dart';

abstract class LeadershipChatRemoteDataSource {
  Future<List<LeadershipMessageModel>> getMessages(
    String circleId, {
    int page = 1,
  });
  Future<LeadershipMessageModel> sendMessage(
    String circleId,
    String text, {
    List<File>? files,
  });
  Future<void> deleteMessage(
    String circleId,
    String messageId, {
    bool forEveryone = false,
  });
  Future<void> markAsRead(String circleId);
  Future<Map<String, dynamic>> getLeadershipMembers(String circleId);
}

class LeadershipChatRemoteDataSourceImpl
    implements LeadershipChatRemoteDataSource {
  final ApiService _apiService;

  LeadershipChatRemoteDataSourceImpl(this._apiService);

  @override
  Future<List<LeadershipMessageModel>> getMessages(
    String circleId, {
    int page = 1,
  }) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/messages?page=$page',
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(body);

      List messagesRaw = [];
      if (decoded is List) {
        messagesRaw = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final data = decoded['data'] ?? decoded;
        if (data is List) {
          messagesRaw = data;
        } else if (data is Map<String, dynamic>) {
          final possibleItems = data['items'] ?? data['data'] ?? data['messages'];
          if (possibleItems is List) {
            messagesRaw = possibleItems;
          }
        }
      }

      return messagesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => LeadershipMessageModel.fromJson(e))
          .toList();
    }
    throw Exception('Failed to load messages: ${response.statusCode}');
  }

  @override
  Future<LeadershipMessageModel> sendMessage(
    String circleId,
    String text, {
    List<File>? files,
  }) async {
    final uri = _apiService.getUri(
      '/circles/$circleId/leadership-chat/messages',
    );
    final token = await _apiService.getToken();
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    final msgText = text.trim();
    request.fields['circle_id'] = circleId;
    request.fields['message_text'] = msgText;
    request.fields['content'] = msgText;
    request.fields['message'] = msgText;
    request.fields['msg'] = msgText;
    request.fields['message_body'] = msgText;

    if (files != null && files.isNotEmpty) {
      final msgType = _determineMessageType(files);
      request.fields['message_type'] = msgType;
      request.fields['type'] = msgType;

      for (final file in files) {
        final fileName = path.basename(file.path);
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

        // Extensive fallbacks for single file uploads
        if (files.length == 1) {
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
    } else {
      request.fields['message_type'] = 'text';
      request.fields['type'] = 'text';
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded['data'] ?? decoded;
      return LeadershipMessageModel.fromJson(data is List ? data.first : data);
    }
    throw Exception('Failed to send message: ${response.statusCode}');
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
    if (p.contains('.mp4') ||
        p.contains('.mov') ||
        p.contains('.avi') ||
        p.contains('.webm')) {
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

  @override
  Future<void> deleteMessage(
    String circleId,
    String messageId, {
    bool forEveryone = false,
  }) async {
    final endpoint = forEveryone ? 'delete-for-everyone' : 'delete-for-me';
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/$messageId/$endpoint',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to delete message');
    }
  }

  @override
  Future<void> markAsRead(String circleId) async {
    final response = await _apiService.post(
      '/circles/$circleId/leadership-chat/messages/read',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to mark messages as read');
    }
  }

  @override
  Future<Map<String, dynamic>> getLeadershipMembers(String circleId) async {
    final response = await _apiService.get(
      '/circles/$circleId/leadership-chat/members',
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(body);
      final data = decoded['data'] ?? decoded;
      return data is Map<String, dynamic> ? data : {};
    }
    throw Exception(
      'Failed to fetch leadership members: ${response.statusCode}',
    );
  }
}
