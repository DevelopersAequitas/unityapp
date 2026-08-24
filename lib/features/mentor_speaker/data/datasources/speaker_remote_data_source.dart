import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import '../models/speaker_submission_model.dart';

abstract class SpeakerRemoteDataSource {
  Future<List<SpeakerSubmissionModel>> getSubmissions();
  Future<Map<String, dynamic>> submitApplication({
    required SpeakerSubmissionModel model,
    File? imageFile,
  });
}

class SpeakerRemoteDataSourceImpl implements SpeakerRemoteDataSource {
  final ApiService apiService;

  const SpeakerRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<SpeakerSubmissionModel>> getSubmissions() async {
    final response = await apiService.get(
      ApiEndpoints.becomeASpeaker,
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>?;
      final data = body?['data'];
      final list = <SpeakerSubmissionModel>[];

      if (data is List) {
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            list.add(SpeakerSubmissionModel.fromJson(item));
          } else if (item is Map) {
            list.add(SpeakerSubmissionModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } else if (data is Map && data['items'] is List) {
        for (final item in data['items']) {
          if (item is Map<String, dynamic>) {
            list.add(SpeakerSubmissionModel.fromJson(item));
          } else if (item is Map) {
            list.add(SpeakerSubmissionModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } else if (data is Map) {
        list.add(SpeakerSubmissionModel.fromJson(Map<String, dynamic>.from(data)));
      }

      return list;
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<Map<String, dynamic>> submitApplication({
    required SpeakerSubmissionModel model,
    File? imageFile,
  }) async {
    final body = model.toJson();

    if (imageFile != null) {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in to submit this application.');
      }

      final uri = apiService.getUri(ApiEndpoints.becomeASpeaker);
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      body.forEach((key, value) {
        request.fields[key] = value.toString();
      });

      final stream = http.ByteStream(imageFile.openRead());
      final length = await imageFile.length();
      final multipartFile = http.MultipartFile(
        'image',
        stream,
        length,
        filename: imageFile.path.split(Platform.pathSeparator).last,
      );
      request.files.add(multipartFile);

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return data;
        }
        return {'message': 'Speaker application submitted successfully.'};
      }

      throw Exception(apiService.extractErrorMessage(response));
    } else {
      final response = await apiService.post(
        ApiEndpoints.becomeASpeaker,
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return data;
        }
        return {'message': 'Speaker application submitted successfully.'};
      }

      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
