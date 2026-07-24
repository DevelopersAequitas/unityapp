import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/introduced_peers/data/models/introduced_peer_model.dart';
import 'package:unity/features/introduced_peers/data/models/introducer_model.dart';
import 'package:unity/features/introduced_peers/data/models/top_introducer_model.dart';
import 'package:unity/services/api_service.dart';

abstract class IntroducedPeersRemoteDataSource {
  Future<List<IntroducedPeerModel>> getIntroducedPeers();
  Future<Map<String, dynamic>> getMemberIntroducedPeers(String memberId);
  Future<IntroducerModel?> getMyIntroducer();
  Future<List<TopIntroducerModel>> getTopIntroducers();
  Future<IntroducedPeerModel> introducePeer(String peerId);
}

class IntroducedPeersRemoteDataSourceImpl
    implements IntroducedPeersRemoteDataSource {
  final ApiService _apiService;

  IntroducedPeersRemoteDataSourceImpl({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  @override
  Future<Map<String, dynamic>> getMemberIntroducedPeers(String memberId) async {
    final response = await _apiService.get(
      ApiEndpoints.memberIntroducedPeers(memberId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic> && jsonBody['data'] != null) {
        final data = jsonBody['data'] as Map<String, dynamic>;
        final count = (data['introduced_peers_count'] as num?)?.toInt() ?? 0;
        final list = (data['introduced_peers'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map((item) => IntroducedPeerModel.fromJson(item))
            .toList();
        return {
          'count': count,
          'peers': list,
        };
      }
      return {'count': 0, 'peers': <IntroducedPeerModel>[]};
    } else {
      throw Exception('Failed to fetch member introduced peers (${response.statusCode})');
    }
  }

  @override
  Future<List<IntroducedPeerModel>> getIntroducedPeers() async {
    final response = await _apiService.get(
      ApiEndpoints.introducedPeers,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      final List<dynamic> dataList = _extractDataList(jsonBody);
      return dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => IntroducedPeerModel.fromJson(item))
          .toList();
    } else {
      throw Exception('Failed to fetch introduced peers (${response.statusCode})');
    }
  }

  @override
  Future<IntroducerModel?> getMyIntroducer() async {
    final response = await _apiService.get(
      ApiEndpoints.introducer,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic> && jsonBody['data'] != null) {
        if (jsonBody['data'] is Map<String, dynamic>) {
          return IntroducerModel.fromJson(
            jsonBody['data'] as Map<String, dynamic>,
          );
        }
      }
      return null;
    } else {
      throw Exception('Failed to fetch introducer info (${response.statusCode})');
    }
  }

  @override
  Future<List<TopIntroducerModel>> getTopIntroducers() async {
    final response = await _apiService.get(
      ApiEndpoints.topIntroducers,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      final List<dynamic> dataList = _extractDataList(jsonBody);
      return dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => TopIntroducerModel.fromJson(item))
          .toList();
    } else {
      throw Exception('Failed to fetch top introducers (${response.statusCode})');
    }
  }

  @override
  Future<IntroducedPeerModel> introducePeer(String peerId) async {
    // Submit request to /introduction-requests
    var response = await _apiService.post(
      ApiEndpoints.introductionRequests,
      body: {
        'introducer_id': peerId,
        'peer_id': peerId,
      },
      requiresAuth: true,
    );

    // If 404 or fails on introduction-requests, fallback to profile/introduced-peers
    if (response.statusCode != 200 && response.statusCode != 201) {
      response = await _apiService.post(
        ApiEndpoints.introducedPeers,
        body: {'peer_id': peerId},
        requiresAuth: true,
      );
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      Map<String, dynamic>? dataMap;
      if (jsonBody is Map<String, dynamic>) {
        if (jsonBody['data'] is Map<String, dynamic>) {
          dataMap = jsonBody['data'] as Map<String, dynamic>;
        } else {
          dataMap = jsonBody;
        }
      }
      if (dataMap != null) {
        // Add pending status indicator if request object returned
        dataMap['is_pending_approval'] = true;
        dataMap['status'] = dataMap['status'] ?? 'pending';
        return IntroducedPeerModel.fromJson(dataMap);
      }
      throw Exception('Invalid response format');
    } else {
      final jsonBody = jsonDecode(response.body);
      final message = jsonBody is Map ? jsonBody['message'] : null;
      throw Exception(message ?? 'Failed to submit introduction request (${response.statusCode})');
    }
  }

  List<dynamic> _extractDataList(dynamic jsonBody) {
    if (jsonBody is Map<String, dynamic>) {
      if (jsonBody['data'] is List) {
        return jsonBody['data'] as List<dynamic>;
      } else if (jsonBody['items'] is List) {
        return jsonBody['items'] as List<dynamic>;
      }
    } else if (jsonBody is List) {
      return jsonBody;
    }
    return [];
  }
}
