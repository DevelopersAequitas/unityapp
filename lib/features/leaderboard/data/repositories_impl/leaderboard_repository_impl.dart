import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/leaderboard/data/datasources/leaderboard_remote_data_source.dart';
import 'package:unity/features/leaderboard/data/models/leaderboard_member_model.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';
import 'package:unity/features/leaderboard/domain/repositories/leaderboard_repository.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  final LeaderboardRemoteDataSource remoteDataSource;
  static const String _coinLeaderboardCacheKey = 'coin_leaderboard_cache_key';

  LeaderboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<LeaderboardMember>> getCoinLeaderboard() async {
    final response = await remoteDataSource.getCoinLeaderboard();
    await cacheCoinLeaderboard(response.members);
    return response.members;
  }

  @override
  Future<List<LeaderboardMember>> getCachedCoinLeaderboard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_coinLeaderboardCacheKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        return decoded
            .map((item) => LeaderboardMemberModel.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error loading coin leaderboard cache: $e');
    }
    return [];
  }

  @override
  Future<void> cacheCoinLeaderboard(List<LeaderboardMember> members) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = members.map((m) {
        if (m is LeaderboardMemberModel) {
          return m.toJson();
        }
        return {
          'rank': m.rank,
          'id': m.id,
          'display_name': m.displayName,
          'first_name': m.firstName,
          'last_name': m.lastName,
          'company_name': m.companyName,
          'category': m.category,
          'profile_photo_url': m.profilePhotoUrl,
          'coins_balance': m.coinsBalance,
          'life_impacted_count': m.lifeImpactedCount,
          'coin_medal_rank': m.coinMedalRank,
          'coin_milestone_title': m.coinMilestoneTitle,
          'coin_milestone_meaning': m.coinMilestoneMeaning,
          'city_name': m.cityName,
        };
      }).toList();
      await prefs.setString(_coinLeaderboardCacheKey, jsonEncode(listJson));
    } catch (e) {
      debugPrint('Error saving coin leaderboard cache: $e');
    }
  }

  @override
  Future<List<CoinHistory>> getCoinHistory() async {
    return await remoteDataSource.getCoinHistory();
  }
}
