import 'package:dio/dio.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/core/constants/api_endpoints.dart';

class AuthService {
  final Dio _dio;
  final String baseUrl = ApiEndpoints.baseUrl;

  AuthService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
            ),
          );

  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    String? password,
    String? passwordConfirmation,
    required String companyName,
    required String designation,
    String? referralCode,
  }) async {
    try {
      final body = <String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone': phone,
        'company_name': companyName,
        'designation': designation,
      };

      if (referralCode != null && referralCode.trim().isNotEmpty) {
        body['referral_code'] = referralCode.trim();
      }

      final p = password?.trim() ?? '';
      if (p.isNotEmpty) {
        body['password'] = p;
        final pc = passwordConfirmation?.trim() ?? '';
        body['password_confirmation'] = pc.isNotEmpty ? pc : p;
      }

      final response = await _dio.post(
        '$baseUrl/auth/register',
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': response.data,
          'message': 'Registration successful',
        };
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Registration failed',
        };
      }
    } on DioException catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': 'DioException: ${e.response?.statusCode} ${e.response?.data ?? e.message}'};
      }
      if (e.response != null) {
        // Server responded with error
        final errorData = e.response?.data;
        return {
          'success': false,
          'message':
              errorData['message'] ??
              errorData['error'] ??
              'Registration failed. Please try again.',
        };
      } else {
        // Network or other error
        return {
          'success': false,
          'message':
              e.message ?? 'Network error. Please check your connection.',
        };
      }
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': e.toString()};
      }
      return {
        'success': false,
        'message': 'An unexpected error occurred. Please try again.',
      };
    }
  }

  Future<Map<String, dynamic>> validateReferralCode(String code) async {
    try {
      final response = await _dio.get(
        '$baseUrl/referrals/validate',
        queryParameters: {'referral_code': code},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Invalid referral code',
        };
      }
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': e.toString()};
      }
      return {'success': false, 'message': 'Failed to validate referral code'};
    }
  }
}
