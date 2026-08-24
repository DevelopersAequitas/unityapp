import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/maintenance_service.dart';

abstract class MaintenanceRemoteDataSource {
  Future<MaintenanceModel> getMaintenanceStatus();
}

class MaintenanceRemoteDataSourceImpl implements MaintenanceRemoteDataSource {
  final ApiService apiService;

  MaintenanceRemoteDataSourceImpl({required this.apiService});

  @override
  Future<MaintenanceModel> getMaintenanceStatus() async {
    // 1. Check if mock testing overrides are active in MaintenanceService
    if (MaintenanceService.isMockActive) {
      return MaintenanceService.instance.getMockModel();
    }

    try {
      final response = await apiService.get(
        ApiEndpoints.maintenance,
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        Map<String, dynamic>? data;

        if (jsonResponse is Map<String, dynamic>) {
          if (jsonResponse['data'] is Map<String, dynamic>) {
            data = jsonResponse['data'] as Map<String, dynamic>;
          } else if (jsonResponse['data'] == null ||
              jsonResponse['data'] == false ||
              (jsonResponse['data'] is List &&
                  (jsonResponse['data'] as List).isEmpty)) {
            data = null;
          } else if (jsonResponse.containsKey('start_time') ||
              jsonResponse.containsKey('startTime') ||
              jsonResponse['status'] == 'scheduled' ||
              jsonResponse['status'] == 'active') {
            data = jsonResponse;
          }
        }

        if (data != null) {
          return MaintenanceModel.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('[MaintenanceDataSource] Error fetching status: $e');
    }

    return MaintenanceModel.empty;
  }
}
