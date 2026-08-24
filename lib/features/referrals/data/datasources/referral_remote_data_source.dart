import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import '../models/referral_model.dart';
import '../models/referral_stats_model.dart';
import '../models/referral_status_option_model.dart';

abstract class ReferralRemoteDataSource {
  Future<List<ReferralModel>> getReferrals({required String filter});
  Future<ReferralStatsModel> getReferralStats(String userId);
  Future<List<ReferralStatusOptionModel>> getReferralStatuses();
  Future<Map<String, dynamic>> submitReferral({
    required String toUserId,
    required String referralType,
    required String referralDate,
    required String referralOf,
    required String phone,
    String? email,
    String? address,
    required int hotValue,
    String? remarks,
  });
  Future<void> updateReferralStatus({
    required String referralId,
    required int statusId,
  });
}

class ReferralRemoteDataSourceImpl implements ReferralRemoteDataSource {
  final ApiService apiService;

  const ReferralRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<ReferralModel>> getReferrals({required String filter}) async {
    final response = await apiService.get(
      ApiEndpoints.referralsWithFilter(filter),
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      final items = _extractItems(data);
      final isGiven = filter == 'given';
      final list = <ReferralModel>[];

      for (var item in items) {
        if (item is Map<String, dynamic>) {
          list.add(ReferralModel.fromJson(item, isGiven: isGiven));
        } else if (item is Map) {
          list.add(ReferralModel.fromJson(Map<String, dynamic>.from(item), isGiven: isGiven));
        }
      }

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<ReferralStatsModel> getReferralStats(String userId) async {
    final response = await apiService.get(
      ApiEndpoints.referralStats(userId),
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      if (data['success'] == true && data['data'] != null) {
        return ReferralStatsModel.fromJson(Map<String, dynamic>.from(data['data']));
      }
      return const ReferralStatsModel(givenCount: 0, receivedCount: 0);
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<List<ReferralStatusOptionModel>> getReferralStatuses() async {
    final response = await apiService.get(
      ApiEndpoints.referralStatuses,
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      if (data['success'] == true && data['data'] is List) {
        final list = <ReferralStatusOptionModel>[];
        for (final item in data['data']) {
          if (item is Map<String, dynamic>) {
            list.add(ReferralStatusOptionModel.fromJson(item));
          } else if (item is Map) {
            list.add(ReferralStatusOptionModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        return list;
      }
    }

    // Fallback options
    return const [
      ReferralStatusOptionModel(id: 1, name: 'Not Contacted Yet'),
      ReferralStatusOptionModel(id: 2, name: 'Contacted'),
      ReferralStatusOptionModel(id: 3, name: 'No Response'),
      ReferralStatusOptionModel(id: 4, name: 'Got The Business'),
      ReferralStatusOptionModel(id: 5, name: 'Got things done'),
      ReferralStatusOptionModel(id: 6, name: 'Did Not Get The Business'),
      ReferralStatusOptionModel(id: 7, name: 'Not a Good Fit'),
      ReferralStatusOptionModel(id: 8, name: 'Confidential'),
    ];
  }

  @override
  Future<Map<String, dynamic>> submitReferral({
    required String toUserId,
    required String referralType,
    required String referralDate,
    required String referralOf,
    required String phone,
    String? email,
    String? address,
    required int hotValue,
    String? remarks,
  }) async {
    final body = {
      'to_user_id': toUserId,
      'referral_type': referralType,
      'referral_date': referralDate,
      'referral_of': referralOf,
      'phone': phone,
      if (email != null && email.isNotEmpty) 'email': email,
      if (address != null && address.isNotEmpty) 'address': address,
      'hot_value': hotValue,
      if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
    };

    final response = await apiService.post(
      ApiEndpoints.referrals,
      body: body,
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
      return {'message': 'Referral submitted successfully!'};
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<void> updateReferralStatus({
    required String referralId,
    required int statusId,
  }) async {
    final response = await apiService.patch(
      ApiEndpoints.referralStatus(referralId),
      body: {'status_id': statusId},
      requiresAuth: true,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw Exception(apiService.extractErrorMessage(response));
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return data['items'] as List<dynamic>;
      } else if (data.containsKey('data') && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    } else if (data is List) {
      return data;
    }
    return [];
  }
}
