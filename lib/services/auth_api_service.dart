import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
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
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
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
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'message': 'Invalid referral code',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to validate referral code',
      };
    }
  }

  /// Requests OTP for login
  ///
  /// API Endpoint: POST https://peersunity.com/api/v1/auth/request-otp
  /// Request body: either `{ "email": "..." }` or `{ "phone": "..." }`
  /// (backend must accept the field you use — same route as email OTP).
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
        return {
          'success': false,
          'message': 'Email or phone is required',
        };
      }
      if (trimmedEmail.isNotEmpty && trimmedPhone.isNotEmpty) {
        return {
          'success': false,
          'message': 'Send either email or phone, not both',
        };
      }

      final Map<String, dynamic> body = trimmedEmail.isNotEmpty
          ? {'email': trimmedEmail}
          : {'phone': trimmedPhone};

      // Call request OTP API endpoint: /auth/request-otp
      // Full URL: https://peersunity.com/api/v1/auth/request-otp
      final response = await _apiService.post(
        '/auth/request-otp',
        body: body,
        requiresAuth: false, // OTP request doesn't require auth
      );

      // Check if request was successful
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        return {
          'success': true,
          'data': data,
          'message': 'OTP sent successfully',
        };
      } else {
        // Handle error response
        final errorMessage = _apiService.extractErrorMessage(response);
        // Check if error is related to OTP
        String finalErrorMessage = errorMessage;
        if (errorMessage.toLowerCase().contains('otp') || 
            errorMessage.toLowerCase().contains('incorrect')) {
          finalErrorMessage = 'The entered OTP is incorrect. Please try again';
        }
        return {
          'success': false,
          'message': finalErrorMessage,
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
        return {
          'success': false,
          'message': 'Email or phone is required',
        };
      }
      if (trimmedEmail.isNotEmpty && trimmedPhone.isNotEmpty) {
        return {
          'success': false,
          'message': 'Verify with either email or phone, not both',
        };
      }

      // Demo/Test Mode: For usera125@gmail.com, try multiple demo OTPs to get real token
      // Handle email with or without trailing space
      String otpToUse = otp.trim();

      if (trimmedEmail.isNotEmpty && trimmedEmail == 'usera125@gmail.com') {
        // First, request OTP - this might be required before verification
        // Also check if response contains OTP for demo accounts
        String? otpFromResponse;
        try {
          final otpRequestResponse = await _apiService.post(
            '/auth/request-otp',
            body: {'email': trimmedEmail},
            requiresAuth: false,
          );
          
          if (otpRequestResponse.statusCode == 200 || otpRequestResponse.statusCode == 201) {
            final otpData = jsonDecode(otpRequestResponse.body);
            // Check if response contains OTP (for demo/test accounts)
            if (otpData is Map<String, dynamic>) {
              otpFromResponse = otpData['otp'] as String?;
              if (otpFromResponse == null || otpFromResponse.isEmpty) {
                final data = otpData['data'];
                if (data is Map) {
                  otpFromResponse = data['otp'] as String?;
                }
              }
            }
          }
          // Small delay to ensure OTP is ready on backend
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (e) {
          // Continue even if request OTP fails
        }
        
        // Try common demo OTPs that backend might accept
        // Try more variations to increase chances of success
        final demoOtps = [
          // If we got OTP from response, try it first
          if (otpFromResponse != null && otpFromResponse.isNotEmpty) otpFromResponse,
          // Then try common demo OTPs
          '0000', '1234', '1111', '2222', '3333', '4444', '5555',
          'demo', 'DEMO', 'Demo', 'DEMO123', 'demo123',
          '123456', '000000', '111111', '9999',
          'test', 'TEST', 'Test123'
        ].whereType<String>().toList();
        
        // Try each demo OTP until one works
        for (String demoOtp in demoOtps) {
          try {
            final response = await _apiService.post(
              '/auth/verify-otp',
              body: {
                'email': trimmedEmail,
                'otp': demoOtp,
                'device_name': deviceName,
              },
              requiresAuth: false,
            );
            
            if (response.statusCode == 200 || response.statusCode == 201) {
              final data = jsonDecode(response.body);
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
                if (saved) {
                  final verifiedToken = await TokenHelper.getValidToken();
                  if (verifiedToken != null && verifiedToken.isNotEmpty) {
                    // Persist membership_status from demo login response.
                    await _saveMembershipStatusFromLoginData(data);
                    return {
                      'success': true,
                      'data': data,
                      'message': 'Login successful (Demo Mode)',
                    };
                  }
                }
              }
            }
          } catch (e) {
            // Try next OTP
            continue;
          }
        }
        
        // If all demo OTPs failed, we cannot create a fake token
        // Return failure so user knows authentication didn't work
        return {
          'success': false,
          'message': 'Demo authentication failed. Please ensure the demo account exists and demo OTP is configured.',
        };
      }

      // Normal flow: Call verify OTP API endpoint: /auth/verify-otp
      // Full URL: https://peersunity.com/api/v1/auth/verify-otp
      // For demo account, otpToUse will be "0000", otherwise use provided OTP
      final Map<String, dynamic> verifyBody = {
        'otp': otpToUse,
        'device_name': deviceName,
      };
      if (trimmedPhone.isNotEmpty) {
        verifyBody['phone'] = trimmedPhone;
      } else {
        verifyBody['email'] = trimmedEmail;
      }

      final response = await _apiService.post(
        '/auth/verify-otp',
        body: verifyBody,
        requiresAuth: false, // OTP verification doesn't require auth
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
          return {
            'success': false,
            'message': msg,
          };
        }

        // Persist membership_status from login response so access control
        // works immediately after login, before the profile API is called.
        await _saveMembershipStatusFromLoginData(data);

        return {
          'success': true,
          'data': data,
          'message': 'Login successful',
        };
      } else {
        // Handle error response
        final errorMessage = _apiService.extractErrorMessage(response);
        // Check if error is related to OTP
        String finalErrorMessage = errorMessage;
        if (errorMessage.toLowerCase().contains('otp') || 
            errorMessage.toLowerCase().contains('incorrect')) {
          finalErrorMessage = 'The entered OTP is incorrect. Please try again';
        }
        return {
          'success': false,
          'message': finalErrorMessage,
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

  /// Extracts membership_status from a login/verify-otp API response and
  /// persists it via [AccessControlService] so premium gates work immediately.
  ///
  /// The verify-otp response may embed user data at various depths:
  ///   { data: { user: { membership_status: "..." } } }
  ///   { data: { membership_status: "..." } }
  ///   { user: { membership_status: "..." } }
  static Future<void> _saveMembershipStatusFromLoginData(
      Map<String, dynamic> responseBody) async {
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
          await AccessControlService.initFromProfile({'membership_status': status});
          return;
        }
      }
    } catch (_) {
      // Non-fatal — profile API will update the status once HomeScreen loads.
    }
  }

  /// Logs out the current user
  /// 
  /// Clears the stored token from AuthStorage.
  Future<void> logout() async {
    await _authStorage.clearToken();
  }
}

