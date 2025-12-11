import 'package:dio/dio.dart';

class AuthService {
  final Dio _dio;
  final String baseUrl = 'https://peersunity.com/api/v1';

  AuthService({Dio? dio}) 
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
            ));

  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String companyName,
    required String designation,
  }) async {
    try {
      final response = await _dio.post(
        '$baseUrl/auth/register',
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          'phone': phone,
          'password': password,
          'password_confirmation': passwordConfirmation,
          'company_name': companyName,
          'designation': designation,
        },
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
      if (e.response != null) {
        // Server responded with error
        final errorData = e.response?.data;
        return {
          'success': false,
          'message': errorData['message'] ??
              errorData['error'] ??
              'Registration failed. Please try again.',
        };
      } else {
        // Network or other error
        return {
          'success': false,
          'message': e.message ?? 'Network error. Please check your connection.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'An unexpected error occurred. Please try again.',
      };
    }
  }
}

