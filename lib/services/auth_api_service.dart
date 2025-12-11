import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/utils/token_helper.dart';

/// AuthApiService - Handles authentication-related API calls
/// 
/// This service provides methods for login and registration.
/// After successful authentication, tokens are automatically saved to AuthStorage.
class AuthApiService {
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();

  /// Registers a new user
  /// 
  /// Sends registration data to the API and saves the token on success.
  /// 
  /// Returns: Map with 'success' boolean and 'message' string
  /// On success, token is automatically saved via AuthStorage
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
      final response = await _apiService.post(
        '/auth/register',
        body: {
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          'phone': phone,
          'password': password,
          'password_confirmation': passwordConfirmation,
          'company_name': companyName,
          'designation': designation,
        },
        requiresAuth: false, // Registration doesn't require auth
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        // Extract token from response
        // API response structure: { "data": { "token": { "access_token": "..." } } }
        String? token;
        try {
          final responseData = data['data'];
          if (responseData != null && responseData is Map) {
            final tokenData = responseData['token'];
            if (tokenData != null && tokenData is Map) {
              token = tokenData['access_token'] as String?;
            }
          }
        } catch (e) {
          // Token extraction failed, but registration was successful
          // User might need to login separately
        }

        // Save token if available
        if (token != null && token.isNotEmpty) {
          await _authStorage.saveToken(token);
        }

        return {
          'success': true,
          'data': data,
          'message': 'Registration successful',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(response),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Logs in an existing user
  /// 
  /// API Endpoint: POST https://peersunity.com/api/v1/auth/login
  /// Request Body: { "email": "...", "password": "..." }
  /// 
  /// Sends login credentials to the API and saves the token on success.
  /// 
  /// Returns: Map with 'success' boolean and 'message' string
  /// On success, token is automatically saved via AuthStorage
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      // Call login API endpoint: /auth/login
      // Full URL: https://peersunity.com/api/v1/auth/login
      final response = await _apiService.post(
        '/auth/login',
        body: {
          'email': email.trim(),
          'password': password,
        },
        requiresAuth: false, // Login doesn't require auth
      );

      // Check if request was successful
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        // Extract token from response using TokenHelper
        // This handles multiple API response formats
        String? token = TokenHelper.extractToken(data);

        // If token extraction failed, try alternative methods
        if (token == null || token.isEmpty) {
          // Try to extract from response body directly
          if (data is Map<String, dynamic>) {
            // Try common token field names
            token = data['token'] as String?;
            if (token == null || token.isEmpty) {
              token = data['access_token'] as String?;
            }
            if (token == null || token.isEmpty) {
              final responseData = data['data'];
              if (responseData is Map) {
                token = responseData['token'] as String?;
                if (token == null || token.isEmpty) {
                  token = responseData['access_token'] as String?;
                }
                // Try nested token structure
                if (token == null || token.isEmpty) {
                  final tokenObj = responseData['token'];
                  if (tokenObj is Map) {
                    token = tokenObj['access_token'] as String?;
                  }
                }
              }
            }
          }
        }

        // Save token if available
        // This is critical - token must be saved for persistent login
        if (token != null && token.isNotEmpty && token.trim().isNotEmpty) {
          // Save and verify token was saved correctly
          final saved = await TokenHelper.saveAndVerifyToken(token.trim());
          
          if (!saved) {
            // Token save/verification failed - this is a critical error
            return {
              'success': false,
              'message': 'Failed to save authentication token. Please try again.',
            };
          }
          
          // Final verification - get token from storage
          final verifiedToken = await TokenHelper.getValidToken();
          if (verifiedToken == null || verifiedToken.isEmpty) {
            return {
              'success': false,
              'message': 'Token verification failed. Please try again.',
            };
          }
        } else {
          // No token in response - this might be an API issue
          // But still return success if API says it's successful
          // User might need to login again later
          return {
            'success': true,
            'data': data,
            'message': 'Login successful, but no token received. You may need to login again.',
          };
        }

        return {
          'success': true,
          'data': data,
          'message': 'Login successful',
        };
      } else {
        // Handle error response
        final errorMessage = _apiService.extractErrorMessage(response);
        return {
          'success': false,
          'message': errorMessage,
        };
      }
    } catch (e) {
      // Handle network or parsing errors
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Logs out the current user
  /// 
  /// Clears the stored token from AuthStorage.
  Future<void> logout() async {
    await _authStorage.clearToken();
  }
}

