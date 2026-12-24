import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/network_member_model.dart';
import '../models/network_stats_model.dart';
import '../../../../core/utils/peer_name.dart';

abstract class MyNetworkRemoteDataSource {
  Future<NetworkStatsModel> getNetworkStats();
  Future<NetworkMembersResult> getNetworkMembers({int page = 1});
  Future<NetworkStatsModel> generateInviteCode();
}

/// Carries both the member list and the real total from pagination.
class NetworkMembersResult {
  final List<NetworkMemberModel> members;
  final int total;

  const NetworkMembersResult({required this.members, required this.total});
}

class MyNetworkRemoteDataSourceImpl implements MyNetworkRemoteDataSource {
  final DioClient dioClient;
  const MyNetworkRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<NetworkStatsModel> getNetworkStats() async {
    Map<String, dynamic> combined = {};
    try {
      final response = await dioClient.dio.get(ApiEndpoints.referralsStats);
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      combined.addAll(data);
    } catch (_) {}

    try {
      final validateResponse =
          await dioClient.dio.get(ApiEndpoints.referralsValidate);
      final validateData =
          validateResponse.data['data'] as Map<String, dynamic>? ?? {};
      if (validateData.containsKey('referral_code')) {
        combined['referral_code'] = validateData['referral_code'];
      }
      if (validateData.containsKey('referral_link')) {
        combined['referral_link'] = validateData['referral_link'];
      }
    } catch (_) {}

    return NetworkStatsModel.fromJson(combined);
  }

  @override
  Future<NetworkMembersResult> getNetworkMembers({int page = 1}) async {
    try {
      final membersFuture = dioClient.dio.get(
        ApiEndpoints.referralMembers,
        queryParameters: {'per_page': 20, 'page': page},
      ).then((r) => r as Response?).catchError((_) => null as Response?);

      final visitorsFuture = dioClient.dio.get(
        ApiEndpoints.referralVisitors,
        queryParameters: {'per_page': 20, 'page': page},
      ).then((r) => r as Response?).catchError((_) => null as Response?);

      final results = await Future.wait([membersFuture, visitorsFuture]);
      final membersResponse = results[0];
      final visitorsResponse = results[1];

      List<NetworkMemberModel> allMembers = [];
      int totalCount = 0;

      void parseList(Response? response, {bool isVisitor = false}) {
        if (response == null) return;
        final data = response.data;
        List<dynamic> items = [];
        if (data is Map<String, dynamic>) {
          final d = data['data'];
          if (d is Map<String, dynamic>) {
            if (d['items'] is List) {
              items = d['items'] as List;
            }
            final pagination = d['pagination'] as Map<String, dynamic>?;
            if (pagination != null) {
              totalCount += (pagination['total'] as num?)?.toInt() ?? items.length;
            } else {
              totalCount += items.length;
            }
          } else if (d is List) {
            items = d;
            totalCount += items.length;
          }
        } else if (data is List) {
          items = data;
          totalCount += items.length;
        }

        for (final item in items) {
          if (item is Map<String, dynamic>) {
            final map = Map<String, dynamic>.from(item);
            if (isVisitor) {
              map['referral_type'] = 'event_visitor';
            }
            final member = NetworkMemberModel.fromJson(map);
            if (hasRealPeerName(member.name)) allMembers.add(member);
          }
        }
      }

      parseList(membersResponse, isVisitor: false);
      parseList(visitorsResponse, isVisitor: true);

      return NetworkMembersResult(
        members: allMembers,
        total: totalCount > 0 ? totalCount : allMembers.length,
      );
    } catch (_) {
      return const NetworkMembersResult(members: [], total: 0);
    }
  }

  @override
  Future<NetworkStatsModel> generateInviteCode() async {
    try {
      final response = await dioClient.dio.get(ApiEndpoints.referralsValidate);
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      if (data.isNotEmpty) {
        return NetworkStatsModel.fromJson(data);
      }
    } catch (_) {}

    final response =
        await dioClient.dio.post(ApiEndpoints.generateReferralCode);
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return NetworkStatsModel.fromJson(data);
  }
}
