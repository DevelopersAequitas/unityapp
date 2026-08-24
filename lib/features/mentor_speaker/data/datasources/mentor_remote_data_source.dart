import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import '../models/mentor_submission_model.dart';

abstract class MentorRemoteDataSource {
  Future<List<MentorSubmissionModel>> getSubmissions();
  Future<Map<String, dynamic>> submitApplication(MentorSubmissionModel model);
}

class MentorRemoteDataSourceImpl implements MentorRemoteDataSource {
  final ApiService apiService;

  const MentorRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<MentorSubmissionModel>> getSubmissions() async {
    final response = await apiService.get(
      ApiEndpoints.becomeAMentor,
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>?;
      final data = body?['data'];
      final list = <MentorSubmissionModel>[];

      if (data is List) {
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            list.add(MentorSubmissionModel.fromJson(item));
          } else if (item is Map) {
            list.add(MentorSubmissionModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } else if (data is Map && data['items'] is List) {
        for (final item in data['items']) {
          if (item is Map<String, dynamic>) {
            list.add(MentorSubmissionModel.fromJson(item));
          } else if (item is Map) {
            list.add(MentorSubmissionModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } else if (data is Map) {
        list.add(MentorSubmissionModel.fromJson(Map<String, dynamic>.from(data)));
      }

      return list;
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<Map<String, dynamic>> submitApplication(MentorSubmissionModel model) async {
    final response = await apiService.post(
      ApiEndpoints.becomeAMentor,
      body: model.toJson(),
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {'message': 'Mentor application submitted successfully.'};
    }

    throw Exception(apiService.extractErrorMessage(response));
  }
}
