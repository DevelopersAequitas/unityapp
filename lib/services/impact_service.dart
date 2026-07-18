import 'dart:convert';

import 'package:unity/services/api_service.dart';

class ImpactService {
  final ApiService _apiService = ApiService();

  Future<List<String>> fetchImpactActions() async {
    final response = await _apiService.get(
      '/impacts/actions',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return const <String>[];

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) return const <String>[];

    final actions = data['actions'];
    if (actions is! List) return const <String>[];

    return actions
        .map((e) => e?.toString() ?? '')
        .where((s) => s.trim().isNotEmpty)
        .toList();
  }

  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    final response = await _apiService.post(
      '/life-impact',
      requiresAuth: true,
      body: <String, dynamic>{
        'date': dateIso,
        'action': action,
        'impacted_peer_id': impactedPeerId,
        'story_to_share': (storyToShare ?? '').trim().isEmpty
            ? null
            : storyToShare!.trim(),
        'additional_remarks': (additionalRemarks ?? '').trim().isEmpty
            ? null
            : additionalRemarks!.trim(),
      },
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'success': true, 'data': decoded};
  }

  /// Fetch the impacts submitted by the current user.
  ///
  /// Endpoint:
  /// - GET `/life-impact/my`
  ///
  /// Response (expected):
  /// - `{ data: { total_life_impacted: int, items: [...], pagination: {...} } }`
  Future<Map<String, dynamic>> fetchMyImpacts({int page = 1}) async {
    final response = await _apiService.get(
      '/life-impact/my?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return <String, dynamic>{
        'total_life_impacted': 0,
        'items': const <Map<String, dynamic>>[],
        'pagination': const <String, dynamic>{},
      };
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      return <String, dynamic>{
        'total_life_impacted': 0,
        'items': const <Map<String, dynamic>>[],
        'pagination': const <String, dynamic>{},
      };
    }

    final total = (data['total_life_impacted'] is num)
        ? (data['total_life_impacted'] as num).toInt()
        : int.tryParse(data['total_life_impacted']?.toString() ?? '') ?? 0;
    final itemsRaw = data['items'];
    final items = (itemsRaw is List)
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final pagination = data['pagination'] is Map<String, dynamic>
        ? (data['pagination'] as Map<String, dynamic>)
        : const <String, dynamic>{};

    return <String, dynamic>{
      'total_life_impacted': total,
      'items': items,
      'pagination': pagination,
    };
  }
}
