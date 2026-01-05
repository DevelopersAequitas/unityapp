import 'dart:convert';
import 'package:unity/services/api_service.dart';

/// CoinService - Service for fetching coins from API
class CoinService {
  final ApiService _apiService = ApiService();

  /// Fetches coins balance from the API
  /// 
  /// Returns a map with:
  /// - success: bool
  /// - data: Map containing user_id and coins_balance
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchCoins() async {
    try {
      final response = await _apiService.get(
        '/me/coins',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': data['message'] ?? 'Coins balance fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message': errorData['message'] ?? 'Failed to fetch coins',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching coins: ${e.toString()}',
      };
    }
  }

  /// Fetches coin history from the API
  /// 
  /// Returns a map with:
  /// - success: bool
  /// - data: Map containing current_coins_balance and items array
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchCoinHistory() async {
    try {
      final response = await _apiService.get(
        '/coins/history',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': data['message'] ?? 'Coins history fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message': errorData['message'] ?? 'Failed to fetch coin history',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching coin history: ${e.toString()}',
      };
    }
  }
}


