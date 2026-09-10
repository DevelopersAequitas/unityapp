import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/utils/token_helper.dart';
import 'package:unity/core/constants/app_environment.dart';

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

      final response = await _apiService.post(
        '/auth/register',
        body: body,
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
          // Token extraction failed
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
      final errStr = e.toString().toLowerCase();
      final isOffline =
          errStr.contains('socketexception') ||
          errStr.contains('network') ||
          errStr.contains('connection') ||
          errStr.contains('failed host lookup') ||
          errStr.contains('timeout') ||
          errStr.contains('timed out') ||
          errStr.contains('offline');
      return {
        'success': false,
        'message': isOffline
            ? 'You are offline. Connect to network.'
            : (AppEnvironment.flavor == Flavor.dev
                  ? e.toString()
                  : 'Network error. Please check your connection.'),
      };
    }
  }

  Future<Map<String, dynamic>> validateReferralCode(String code) async {
    try {
      final response = await _apiService.get(
        '/referrals/validate?referral_code=$code',
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Invalid referral code'};
      }
    } catch (e) {
      return {
        'success': false,
        'message': AppEnvironment.flavor == Flavor.dev
            ? e.toString()
            : 'Failed to validate referral code',
      };
    }
  }

  /// Checks whether an email or phone number is already registered in the system.
  ///
  /// Returns a Map with:
  /// - `available`: `true` if identifier is NOT yet registered (can proceed with new registration)
  /// - `available`: `false` if identifier IS already registered
  /// - `message`: User-friendly status or error message
  Future<Map<String, dynamic>> checkIdentifierAvailability({
    String? email,
    String? phone,
  }) async {
    try {
      final trimmedEmail = email?.trim() ?? '';
      final trimmedPhone = phone?.trim() ?? '';
      if (trimmedEmail.isEmpty && trimmedPhone.isEmpty) {
        return {'available': true, 'message': 'Email or phone required'};
      }

      final isPhone = trimmedPhone.isNotEmpty;
      final endpoint =
          isPhone ? '/auth/request-whatsapp-otp' : '/auth/request-otp';
      final Map<String, dynamic> body = isPhone
          ? {'mobile': trimmedPhone, 'phone': trimmedPhone}
          : {'email': trimmedEmail};

      final response = await _apiService.post(
        endpoint,
        body: body,
        requiresAuth: false,
      );

      // Status 404 indicates user does not exist -> available to register
      if (response.statusCode == 404) {
        return {'available': true, 'message': 'Available'};
      }

      // Status 200 or 403 indicates user already exists in system
      if (response.statusCode == 200 || response.statusCode == 403) {
        return {
          'available': false,
          'message': isPhone
              ? 'This phone number is already registered.'
              : 'This email is already registered.',
        };
      }

      // Check response body message
      try {
        final data = jsonDecode(response.body);
        final msg = (data['message'] ?? '').toString().toLowerCase();
        if (msg.contains('not registered') ||
            msg.contains('not found') ||
            msg.contains('no account')) {
          return {'available': true, 'message': 'Available'};
        }
        if (msg.contains('already') ||
            msg.contains('exists') ||
            msg.contains('under review') ||
            msg.contains('approved') ||
            msg.contains('otp sent')) {
          return {
            'available': false,
            'message': isPhone
                ? 'This phone number is already registered.'
                : 'This email is already registered.',
          };
        }
      } catch (_) {}

      return {'available': true, 'message': 'Available'};
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      final isOffline =
          errStr.contains('socketexception') ||
          errStr.contains('network') ||
          errStr.contains('connection') ||
          errStr.contains('failed host lookup') ||
          errStr.contains('timeout') ||
          errStr.contains('timed out') ||
          errStr.contains('offline');
      if (isOffline) {
        return {
          'available': false,
          'isOffline': true,
          'message': 'You are offline. Connect to network.',
        };
      }
      return {'available': true, 'message': 'Available'};
    }
  }

  /// Requests OTP for login
  ///
  /// API Endpoint: POST https://peersunity.com/api/v1/auth/request-otp (email)
  /// or POST https://peersunity.com/api/v1/auth/request-whatsapp-otp (phone)
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  Future<Map<String, dynamic>> requestOtp({
    String? email,
    String? phone,
  }) async {
    try {
      final trimmedEmail = email?.trim() ?? '';
      final trimmedPhone = phone?.trim() ?? '';
      if (trimmedEmail.isEmpty && trimmedPhone.isEmpty) {
        return {'success': false, 'message': 'Email or phone is required'};
      }
      if (trimmedEmail.isNotEmpty && trimmedPhone.isNotEmpty) {
        return {
          'success': false,
          'message': 'Send either email or phone, not both',
        };
      }

      final isPhone = trimmedPhone.isNotEmpty;
      final endpoint = isPhone ? '/auth/request-whatsapp-otp' : '/auth/request-otp';
      final Map<String, dynamic> body = isPhone
          ? {'mobile': trimmedPhone, 'phone': trimmedPhone}
          : {'email': trimmedEmail};

      final resolvedUrl = '${AppEnvironment.baseUrl}$endpoint';
      debugPrint('[AuthApiService] REQUEST OTP:');
      debugPrint('  - URL: $resolvedUrl');
      debugPrint('  - Method: POST');
      debugPrint('  - Body: $body');

      // Call request OTP API endpoint
      final response = await _apiService.post(
        endpoint,
        body: body,
        requiresAuth: false, // OTP request doesn't require auth
      );

      debugPrint('[AuthApiService] REQUEST OTP RESPONSE:');
      debugPrint('  - Status Code: ${response.statusCode}');
      debugPrint('  - Body: ${response.body}');

      // Check if request was successful
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        return {
          'success': true,
          'data': data,
          'message': 'OTP sent successfully',
        };
      } else {
        debugPrint(
          '[AuthApiService] REQUEST OTP FAILED (Status: ${response.statusCode})',
        );
        // Handle error response
        String errorMessage = _apiService.extractErrorMessage(response);

        // Check for specific backend database issues on dev
        if (response.statusCode >= 500 &&
            (response.body.contains('otp_codes') ||
                errorMessage.toLowerCase().contains('otp_codes'))) {
          errorMessage =
              'Server database error: The "otp_codes" table is missing on the server. Please run backend database migrations.';
        }

        return {'success': false, 'message': errorMessage};
      }
    } catch (e) {
      // Handle network or parsing errors
      final errStr = e.toString().toLowerCase();
      final isOffline =
          errStr.contains('socketexception') ||
          errStr.contains('network') ||
          errStr.contains('connection') ||
          errStr.contains('failed host lookup') ||
          errStr.contains('timeout') ||
          errStr.contains('timed out') ||
          errStr.contains('offline');
      if (isOffline) {
        return {
          'success': false,
          'message': 'You are offline. Connect to network.',
        };
      }
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': e.toString()};
      }
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Verifies OTP and logs in the user
  ///
  /// API Endpoint: POST https://peersunity.com/api/v1/auth/verify-otp
  /// Request body: `{ "email"|"phone", "otp", "device_name" }` — use exactly
  /// one of `email` or `phone` to match how OTP was requested.
  ///
  /// Sends OTP verification to the API and saves the token on success.
  ///
  /// Demo/Test Mode:
  /// - For email: usera125@gmail.com, bypasses API call and returns mock success
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  /// On success, token is automatically saved via AuthStorage
  Future<Map<String, dynamic>> verifyOtp({
    String? email,
    String? phone,
    required String otp,
    required String deviceName,
  }) async {
    try {
      final trimmedEmail = (email?.trim().toLowerCase() ?? '');
      final trimmedPhone = phone?.trim() ?? '';
      if (trimmedEmail.isEmpty && trimmedPhone.isEmpty) {
        return {'success': false, 'message': 'Email or phone is required'};
      }
      if (trimmedEmail.isNotEmpty && trimmedPhone.isNotEmpty) {
        return {
          'success': false,
          'message': 'Verify with either email or phone, not both',
        };
      }

      // Demo/Test Mode: For usera125@gmail.com, \try multiple demo OTPs to get real token
      // Handle email with or without trailing space
      String otpToUse = otp.trim();

      // Normal flow: Call verify OTP API endpoint
      final isPhone = trimmedPhone.isNotEmpty;
      final endpoint =
          isPhone ? '/auth/verify-whatsapp-otp' : '/auth/verify-otp';
      final Map<String, dynamic> verifyBody = isPhone
          ? {
              'mobile': trimmedPhone,
              'phone': trimmedPhone,
              'otp': otpToUse,
              'device_name': deviceName,
            }
          : {'email': trimmedEmail, 'otp': otpToUse, 'device_name': deviceName};

      final resolvedUrl = '${AppEnvironment.baseUrl}$endpoint';
      debugPrint('[AuthApiService] VERIFY OTP:');
      debugPrint('  - URL: $resolvedUrl');
      debugPrint('  - Method: POST');
      debugPrint('  - Body: $verifyBody');

      final response = await _apiService.post(
        endpoint,
        body: verifyBody,
        requiresAuth: false, // OTP verification doesn't require auth
      );

      debugPrint('[AuthApiService] VERIFY OTP RESPONSE:');
      debugPrint('  - Status Code: ${response.statusCode}');
      debugPrint('  - Body: ${response.body}');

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
              'message':
                  'Failed to save authentication token. Please try again.',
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
          // HTTP 200 but no usable token — wrong/expired OTP or malformed body.
          // Do not return success: a stale token could still be in storage and
          // the client would treat this as logged-in and navigate away.
          String msg = 'Invalid or expired code. Please try again.';
          if (data is Map<String, dynamic>) {
            final dynamic m =
                data['message'] ?? data['error'] ?? data['errors'];
            if (m is String && m.trim().isNotEmpty) {
              msg = m.trim();
            } else if (m is Map && m.isNotEmpty) {
              final first = m.values.first;
              if (first is List && first.isNotEmpty) {
                msg = first.first.toString();
              }
            }
          }
          return {'success': false, 'message': msg};
        }

        // Persist membership_status from login response so access control
        // works immediately after login, before the profile API is called.
        await _saveMembershipStatusFromLoginData(data);

        return {'success': true, 'data': data, 'message': 'Login successful'};
      } else {
        debugPrint(
          '[AuthApiService] VERIFY OTP FAILED (Status: ${response.statusCode})',
        );
        // Handle error response
        String errorMessage = _apiService.extractErrorMessage(response);

        if (response.statusCode >= 500 &&
            (response.body.contains('otp_codes') ||
                errorMessage.toLowerCase().contains('otp_codes'))) {
          errorMessage =
              'Server database error: The "otp_codes" table is missing on the server. Please run backend database migrations.';
        } else if (errorMessage.toLowerCase().contains('incorrect') ||
            errorMessage.toLowerCase().contains('invalid') ||
            errorMessage.toLowerCase().contains('does not match') ||
            errorMessage.toLowerCase().contains('wrong')) {
          errorMessage = 'The entered OTP is incorrect. Please try again';
        }
        return {'success': false, 'message': errorMessage};
      }
    } catch (e) {
      // Handle network or parsing errors
      final errStr = e.toString().toLowerCase();
      final isOffline =
          errStr.contains('socketexception') ||
          errStr.contains('network') ||
          errStr.contains('connection') ||
          errStr.contains('failed host lookup') ||
          errStr.contains('timeout') ||
          errStr.contains('timed out') ||
          errStr.contains('offline');
      if (isOffline) {
        return {
          'success': false,
          'message': 'You are offline. Connect to network.',
        };
      }
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': e.toString()};
      }
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Extracts membership_status from a login/verify-otp API response and
  /// persists it via [AccessControlService] so premium gates work immediately.
  ///
  /// The verify-otp response may embed user data at various depths:
  ///   { data: { user: { membership_status: "..." } } }
  ///   { data: { membership_status: "..." } }
  ///   { user: { membership_status: "..." } }
  static Future<void> _saveMembershipStatusFromLoginData(
    Map<String, dynamic> responseBody,
  ) async {
    try {
      // Walk common nesting paths to find a membership_status value.
      final candidates = <Map<String, dynamic>>[
        responseBody,
        if (responseBody['data'] is Map<String, dynamic>)
          responseBody['data'] as Map<String, dynamic>,
        if (responseBody['data'] is Map<String, dynamic> &&
            (responseBody['data'] as Map)['user'] is Map<String, dynamic>)
          (responseBody['data'] as Map)['user'] as Map<String, dynamic>,
        if (responseBody['user'] is Map<String, dynamic>)
          responseBody['user'] as Map<String, dynamic>,
      ];

      for (final map in candidates) {
        final status = map['membership_status']?.toString().trim();
        if (status != null && status.isNotEmpty) {
          await AccessControlService.initFromProfile({
            'membership_status': status,
          });
          return;
        }
      }
    } catch (_) {
      // Non-fatal — profile API will update the status once HomeScreen loads.
    }
  }

  /// Logs in the user using email and password
  ///
  /// API Endpoint: POST https://peersunity.com/api/v1/auth/login
  /// Request body: `{ "email", "password", "device_name" }`
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  /// On success, token is automatically saved via AuthStorage
  Future<Map<String, dynamic>> loginWithPassword({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    try {
      final body = {
        'email': email.trim().toLowerCase(),
        'password': '***', // mask password
        'device_name': deviceName,
      };
      final resolvedUrl = '${AppEnvironment.baseUrl}/auth/login';
      debugPrint('[AuthApiService] LOGIN WITH PASSWORD:');
      debugPrint('  - URL: $resolvedUrl');
      debugPrint('  - Method: POST');
      debugPrint('  - Body: $body');

      final response = await _apiService.post(
        '/auth/login',
        body: {
          'email': email.trim().toLowerCase(),
          'password': password,
          'device_name': deviceName,
        },
        requiresAuth: false,
      );

      debugPrint('[AuthApiService] LOGIN WITH PASSWORD RESPONSE:');
      debugPrint('  - Status Code: ${response.statusCode}');
      debugPrint('  - Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Extract token using TokenHelper
        String? token = TokenHelper.extractToken(data);

        if (token == null || token.isEmpty) {
          if (data is Map<String, dynamic>) {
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

        if (token != null && token.isNotEmpty && token.trim().isNotEmpty) {
          final saved = await TokenHelper.saveAndVerifyToken(token.trim());
          if (!saved) {
            return {
              'success': false,
              'message':
                  'Failed to save authentication token. Please try again.',
            };
          }
          final verifiedToken = await TokenHelper.getValidToken();
          if (verifiedToken == null || verifiedToken.isEmpty) {
            return {
              'success': false,
              'message': 'Token verification failed. Please try again.',
            };
          }
        } else {
          return {
            'success': false,
            'message': 'Authentication failed: token not found.',
          };
        }

        await _saveMembershipStatusFromLoginData(data);

        return {'success': true, 'data': data, 'message': 'Login successful'};
      } else {
        debugPrint(
          'loginWithPassword HTTP Error: ${response.statusCode} - ${response.body}',
        );
        final errorMessage = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMessage};
      }
    } catch (e, stackTrace) {
      debugPrint('loginWithPassword Exception: $e\n$stackTrace');
      final errStr = e.toString().toLowerCase();
      final isOffline =
          errStr.contains('socketexception') ||
          errStr.contains('network') ||
          errStr.contains('connection') ||
          errStr.contains('failed host lookup') ||
          errStr.contains('timeout') ||
          errStr.contains('timed out') ||
          errStr.contains('offline');
      if (isOffline) {
        return {
          'success': false,
          'message': 'You are offline. Connect to network.',
        };
      }
      if (AppEnvironment.flavor == Flavor.dev) {
        return {'success': false, 'message': e.toString()};
      }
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
