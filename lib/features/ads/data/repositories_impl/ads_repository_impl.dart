import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/ads/data/models/ad_model.dart';
import 'package:unity/features/ads/domain/entities/ad_entity.dart';
import 'package:unity/features/ads/domain/repositories/ads_repository.dart';
import 'package:unity/services/api_service.dart';

class AdsRepositoryImpl implements AdsRepository {
  final ApiService _apiService;

  AdsRepositoryImpl({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  @override
  Future<List<AdEntity>> getAds() async {
    try {
      final response = await _apiService.get(ApiEndpoints.ads, requiresAuth: true);
      debugPrint("---------------Ads api response-----------: ${response.body}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          final dataList = decoded['data'];
          if (dataList is List) {
            return dataList
                .whereType<Map<String, dynamic>>()
                .map((json) => AdModel.fromJson(json))
                .toList();
          }
        }
      }
      return [];
    } catch (e) {
      debugPrint('[AdsRepositoryImpl] error fetching ads: $e.');
      return [];
    }
  }
}
