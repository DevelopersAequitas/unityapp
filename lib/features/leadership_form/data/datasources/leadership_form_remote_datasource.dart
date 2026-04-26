import 'dart:convert';
import 'package:unity/features/leadership_form/data/models/leadership_form_submission_model.dart';
import 'package:unity/services/api_service.dart';

abstract class LeadershipFormRemoteDataSource {
  Future<List<LeadershipFormSubmissionModel>> getMySubmissions();
}

class LeadershipFormRemoteDataSourceImpl implements LeadershipFormRemoteDataSource {
  final ApiService _apiService;
  LeadershipFormRemoteDataSourceImpl(this._apiService);

  @override
  Future<List<LeadershipFormSubmissionModel>> getMySubmissions() async {
    final response = await _apiService.get('/forms/leader-interest/my');
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final data = body['data'] ?? {};
      final List items = data['items'] ?? [];
      return items.map((e) => LeadershipFormSubmissionModel.fromJson(e)).toList();
    }
    throw Exception('Failed to load form history');
  }
}
