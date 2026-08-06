import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/impact/data/models/impact_member_model.dart';
import 'package:unity/features/impact/data/models/last_month_activity_model.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/data/datasources/impact_remote_data_source.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/entities/my_impacts_response.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class ImpactRepositoryImpl implements ImpactRepository {
  final ImpactRemoteDataSource remoteDataSource;
  static const String _impactLeaderboardCacheKey = 'impact_leaderboard_cache_key';

  ImpactRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ImpactMember>> getImpactLeaderboard() async {
    final members = await remoteDataSource.getImpactLeaderboard();
    await cacheImpactLeaderboard(members);
    return members;
  }

  @override
  Future<List<ImpactMember>> getCachedImpactLeaderboard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_impactLeaderboardCacheKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        return decoded
            .map((item) => ImpactMemberModel.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error loading impact leaderboard cache: $e');
    }
    return [];
  }

  @override
  Future<void> cacheImpactLeaderboard(List<ImpactMember> members) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = members.map((m) {
        if (m is ImpactMemberModel) {
          return m.toJson();
        }
        return {
          'rank': m.rank,
          'id': m.id,
          'display_name': m.displayName,
          'company_name': m.companyName,
          'category': m.category,
          'profile_photo_url': m.profilePhotoUrl,
          'life_impacted_count': m.lifeImpactedCount,
          'coins_balance': m.coinsBalance,
          'coin_medal_rank': m.coinMedalRank,
          'city_name': m.cityName,
        };
      }).toList();
      await prefs.setString(_impactLeaderboardCacheKey, jsonEncode(listJson));
    } catch (e) {
      debugPrint('Error saving impact leaderboard cache: $e');
    }
  }

  @override
  Future<List<ImpactHistory>> getImpactHistory() async {
    return await remoteDataSource.getImpactHistory();
  }

  @override
  Future<ImpactScriptModel> getMonthlyImpactScript() async {
    return await remoteDataSource.getMonthlyImpactScript();
  }

  @override
  Future<LastMonthActivityModel> getLastMonthActivity() async {
    return await remoteDataSource.getLastMonthActivity();
  }

  @override
  Future<List<String>> fetchImpactActions() async {
    return await remoteDataSource.fetchImpactActions();
  }

  @override
  Future<MyImpactsResponse> fetchMyImpacts({required int page}) async {
    return await remoteDataSource.fetchMyImpacts(page: page);
  }

  @override
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    return await remoteDataSource.submitImpact(
      dateIso: dateIso,
      action: action,
      impactedPeerId: impactedPeerId,
      storyToShare: storyToShare,
      additionalRemarks: additionalRemarks,
    );
  }
}
