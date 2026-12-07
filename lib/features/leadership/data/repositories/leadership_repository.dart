import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../models/leadership_models.dart';

class LeadershipRepository {
  final DioClient _dioClient;

  LeadershipRepository({DioClient? dioClient})
      : _dioClient = dioClient ?? DioClient();

  Future<LeadershipFeedData> fetchAppFeed({String? campaignId}) async {
    final res = await _dioClient.dio.get<Map<String, dynamic>>(
      '/leadership/app/feed',
      queryParameters: {
        if (campaignId != null && campaignId.isNotEmpty)
          'campaign_id': campaignId,
      },
    );
    final data = res.data?['data'];
    if (data is Map) {
      return LeadershipFeedData.fromJson(Map<String, dynamic>.from(data));
    }
    return const LeadershipFeedData();
  }

  Future<LeadershipTrackerData> fetchNominationTracker(String nominationId) async {
    final res = await _dioClient.dio.get<Map<String, dynamic>>(
      '/leadership/app/my-nomination/$nominationId/tracker',
    );
    final data = res.data?['data'];
    if (data is Map) {
      return LeadershipTrackerData.fromJson(Map<String, dynamic>.from(data));
    }
    throw Exception('Unable to load nomination tracker');
  }

  Future<LeadershipVoteResult> castVote({
    required String nominationId,
    String? campaignId,
    required String supportReason,
    String? voterName,
    String? voterEmail,
    String? voterCompany,
    String? voterDesignation,
    String? voterPhone,
    String? voterCity,
  }) async {
    try {
      final res = await _dioClient.dio.post<Map<String, dynamic>>(
        '/leadership/app/votes',
        data: {
          'nomination_id': nominationId,
          if (campaignId != null && campaignId.isNotEmpty)
            'campaign_id': campaignId,
          'support_reason': supportReason,
          if (voterName != null && voterName.isNotEmpty) 'voter_name': voterName,
          if (voterEmail != null && voterEmail.isNotEmpty) 'voter_email': voterEmail,
          if (voterCompany != null && voterCompany.isNotEmpty) 'voter_company': voterCompany,
          if (voterDesignation != null && voterDesignation.isNotEmpty)
            'voter_designation': voterDesignation,
          if (voterPhone != null && voterPhone.isNotEmpty) 'voter_phone': voterPhone,
          if (voterCity != null && voterCity.isNotEmpty) 'voter_city': voterCity,
        },
      );
      final body = res.data ?? const {};
      final data = body['data'] is Map ? body['data'] as Map : const {};
      return LeadershipVoteResult(
        success: body['success'] == true,
        alreadyVoted: body['already_voted'] == true,
        message: (body['message'] ?? 'Your vote has been recorded.').toString(),
        voteReference: data['vote_reference']?.toString(),
      );
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.response?.statusCode == 422 && body is Map) {
        return LeadershipVoteResult(
          success: false,
          alreadyVoted: body['already_voted'] == true,
          message: (body['message'] ?? 'You have already voted for this nominee.').toString(),
        );
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> searchCities(String query) async {
    final res = await _dioClient.dio.get<dynamic>(
      '/leadership/public/cities',
      queryParameters: {'q': query, 'limit': 30},
    );
    final raw = res.data;
    dynamic list;
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      final d = raw['data'];
      if (d is List) {
        list = d;
      } else if (d is Map && d['cities'] is List) {
        list = d['cities'];
      } else if (raw['cities'] is List) {
        list = raw['cities'];
      }
    }
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> submitNomination(Map<String, dynamic> payload) async {
    final res = await _dioClient.dio.post<Map<String, dynamic>>(
      '/leadership/app/nominations',
      data: payload,
    );
    return res.data ?? const {};
  }

  Future<Map<String, dynamic>> fetchForm2Structure(String nominationId) async {
    final res = await _dioClient.dio.get<Map<String, dynamic>>(
      '/leadership/public/nominations/$nominationId/form-2',
    );
    return res.data ?? const {};
  }

  Future<List<LeadershipWinnerHistoryItem>> fetchWinnersHistory({
    int page = 1,
    String? search,
  }) async {
    final res = await _dioClient.dio.get<Map<String, dynamic>>(
      '/leadership/app/winners/history',
      queryParameters: {
        'page': page,
        'per_page': 20,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = res.data?['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => LeadershipWinnerHistoryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> submitForm2(
    String nominationId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _dioClient.dio.post<Map<String, dynamic>>(
      '/leadership/app/form-2/$nominationId/submit',
      data: payload,
    );
    return res.data ?? const {};
  }
}
