import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/feedback/data/models/feedback_category_model.dart';
import 'package:unity/services/api_service.dart';

abstract class FeedbackRemoteDataSource {
  Future<List<FeedbackCategoryModel>> getCategories();
  Future<Map<String, dynamic>> submitFeedback({
    required String subject,
    required String category,
    required String question,
    List<String>? media,
  });
}

class FeedbackRemoteDataSourceImpl implements FeedbackRemoteDataSource {
  final ApiService apiService;

  FeedbackRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<FeedbackCategoryModel>> getCategories() async {
    final response = await apiService.get(
      ApiEndpoints.feedbackCategories,
      requiresAuth: true,
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      if (data['success'] == true && data['data'] is List) {
        final List<dynamic> list = data['data'];
        return list
            .map((json) => FeedbackCategoryModel.fromJson(json))
            .toList();
      }
    }
    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<Map<String, dynamic>> submitFeedback({
    required String subject,
    required String category,
    required String question,
    List<String>? media,
  }) async {
    final body = {
      'subject': subject,
      'category_id': category,
      'question': question,
      'media': media,
    };

    final response = await apiService.post(
      ApiEndpoints.feedback,
      body: body,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      return data;
    }
    throw Exception(apiService.extractErrorMessage(response));
  }
}
