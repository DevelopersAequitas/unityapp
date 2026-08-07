import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/api_endpoints.dart';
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
        ApiEndpoints.coinHistory,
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

  /// Fetches coin-claim activities and their dynamic form fields
  ///
  /// Returns a map with:
  /// - success: bool
  /// - data: Map containing items: [...]
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchCoinClaimActivities() async {
    try {
      final response = await _apiService.get(
        '/coin-claims/activities',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message':
              data['message'] ?? 'Coin claim activities fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message':
              errorData['message'] ?? 'Failed to fetch coin claim activities',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching coin claim activities: ${e.toString()}',
      };
    }
  }

  /// Submits a coin claim for a specific activity with given fields.
  ///
  /// Example body:
  /// {
  ///   "activity_code": "attend_circle_meeting",
  ///   "fields": {
  ///     "meeting_date": "2026-02-14"
  ///   }
  /// }
  Future<Map<String, dynamic>> submitCoinClaim({
    required String activityCode,
    required Map<String, dynamic> fields,
    File? proofFile,
  }) async {
    try {
      final token = await _apiService.getToken();
      final uri = Uri.parse('${ApiService.baseUrl}/coin-claims');

      // 1. If proofFile is provided and exists, perform Multipart request so server 'file' validator succeeds
      if (proofFile != null && await proofFile.exists()) {
        try {
          final request = http.MultipartRequest('POST', uri);
          if (token != null && token.isNotEmpty) {
            request.headers['Authorization'] = 'Bearer $token';
          }
          request.headers['Accept'] = 'application/json';

          request.fields['activity_code'] = activityCode;

          fields.forEach((k, v) {
            if (v != null) {
              request.fields['fields[$k]'] = v.toString();
            }
          });

          final bytes = await proofFile.readAsBytes();
          final filename = proofFile.path.split(Platform.pathSeparator).last;

          fields.forEach((k, v) {
            if (k.contains('proof') || k.contains('file') || k.contains('payment')) {
              request.files.add(http.MultipartFile.fromBytes(
                'files[$k]',
                bytes,
                filename: filename,
              ));
              request.files.add(http.MultipartFile.fromBytes(
                'fields[$k]',
                bytes,
                filename: filename,
              ));
              request.files.add(http.MultipartFile.fromBytes(
                k,
                bytes,
                filename: filename,
              ));
            }
          });

          request.files.add(http.MultipartFile.fromBytes(
            'files[payment_proof_file]',
            bytes,
            filename: filename,
          ));
          request.files.add(http.MultipartFile.fromBytes(
            'fields[payment_proof_file]',
            bytes,
            filename: filename,
          ));
          request.files.add(http.MultipartFile.fromBytes(
            'payment_proof_file',
            bytes,
            filename: filename,
          ));

          final streamedResponse = await request.send();
          final response = await http.Response.fromStream(streamedResponse);

          if (response.statusCode == 200 || response.statusCode == 201) {
            final data = jsonDecode(response.body);
            return {
              'success': true,
              'data': data['data'] ?? data,
              'message': data['message'] ?? 'Coin claim submitted successfully.',
            };
          } else {
            final errorData = jsonDecode(response.body);
            String errorMessage = 'Failed to submit coin claim';

            if (errorData['errors'] != null && errorData['errors'] is Map) {
              final errorsMap = errorData['errors'] as Map;
              final messages = <String>[];
              for (final val in errorsMap.values) {
                if (val is List && val.isNotEmpty) {
                  messages.add(val.first.toString());
                } else if (val != null) {
                  messages.add(val.toString());
                }
              }
              if (messages.isNotEmpty) {
                errorMessage = messages.join('\n');
              } else if (errorData['message'] != null) {
                errorMessage = errorData['message'].toString();
              }
            } else if (errorData['message'] != null) {
              errorMessage = errorData['message'].toString();
            }

            return {
              'success': false,
              'data': null,
              'message': errorMessage,
            };
          }
        } catch (_) {
          // Fall back to JSON POST if multipart request threw network error
        }
      }

      // 2. JSON POST Request
      final response = await _apiService.post(
        '/coin-claims',
        requiresAuth: true,
        body: {
          'activity_code': activityCode,
          'fields': fields,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message':
              data['message'] ?? 'Coin claim submitted successfully.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        String errorMessage = 'Failed to submit coin claim';

        if (errorData['errors'] != null && errorData['errors'] is Map) {
          final errorsMap = errorData['errors'] as Map;
          final messages = <String>[];
          for (final val in errorsMap.values) {
            if (val is List && val.isNotEmpty) {
              messages.add(val.first.toString());
            } else if (val != null) {
              messages.add(val.toString());
            }
          }
          if (messages.isNotEmpty) {
            errorMessage = messages.join('\n');
          } else if (errorData['message'] != null) {
            errorMessage = errorData['message'].toString();
          }
        } else if (errorData['message'] != null) {
          errorMessage = errorData['message'].toString();
        }

        return {
          'success': false,
          'data': null,
          'message': errorMessage,
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error submitting coin claim: ${e.toString()}',
      };
    }
  }

  /// Fetches current user's pending coin-claim requests.
  ///
  /// GET /coin-claims/my?status=pending
  ///
  /// Returns:
  /// - success: bool
  /// - data: Map containing items: [...]
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchPendingCoinClaims() async {
    try {
      final response = await _apiService.get(
        '/coin-claims/my?status=pending',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message':
              data['message'] ?? 'Pending coin claims fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message':
              errorData['message'] ?? 'Failed to fetch pending coin claims',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching pending coin claims: ${e.toString()}',
      };
    }
  }

  /// Fetches current user's approved coin-claim requests.
  ///
  /// GET /coin-claims/my?status=approved
  ///
  /// Returns:
  /// - success: bool
  /// - data: Map containing items: [...]
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchApprovedCoinClaims() async {
    try {
      final response = await _apiService.get(
        '/coin-claims/my?status=approved',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message':
              data['message'] ?? 'Approved coin claims fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message':
              errorData['message'] ?? 'Failed to fetch approved coin claims',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching approved coin claims: ${e.toString()}',
      };
    }
  }

  /// Fetches current user's rejected coin-claim requests.
  ///
  /// GET /coin-claims/my?status=rejected
  ///
  /// Returns:
  /// - success: bool
  /// - data: Map containing items: [...]
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchRejectedCoinClaims() async {
    try {
      final response = await _apiService.get(
        '/coin-claims/my?status=rejected',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message':
              data['message'] ?? 'Rejected coin claims fetched successfully',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message':
              errorData['message'] ?? 'Failed to fetch rejected coin claims',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching rejected coin claims: ${e.toString()}',
      };
    }
  }
}


