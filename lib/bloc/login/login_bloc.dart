import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/utils/token_helper.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/page_sense_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/crashlytics_service.dart';
import 'package:flutter/foundation.dart';

/// LoginBloc - Business Logic Component for Login
/// 
/// Handles OTP-based login business logic and state management.
/// 
/// Flow:
/// 1. Receives OtpRequested event with email
/// 2. Emits LoginLoading state
/// 3. Calls AuthApiService.requestOtp()
/// 4. On success: Emits OtpSent state
/// 5. Receives OtpVerified event with email, otp, and deviceName
/// 6. Calls AuthApiService.verifyOtp()
/// 7. On success: Emits LoginSuccess with token
/// 8. On failure: Emits LoginFailure with error message
/// 
/// Token Handling:
/// - Token is automatically saved by AuthApiService on successful OTP verification
/// - Token is stored in SharedPreferences via AuthStorage
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthApiService authApiService;
  final AuthStorage _authStorage = AuthStorage();

  LoginBloc({required this.authApiService}) : super(const LoginInitial()) {
    // Register event handlers
    on<OtpRequested>(_onOtpRequested);
    on<OtpVerified>(_onOtpVerified);
    on<LoginSubmitted>(_onLoginSubmitted);
  }

  /// Handles OtpRequested event
  /// 
  /// This method:
  /// 1. Validates email format
  /// 2. Calls request OTP API via AuthApiService
  /// 3. Emits appropriate state (OtpSent or LoginFailure)
  /// 
  /// Demo/Test Mode:
  /// - For email: usera125@gmail.com, skips OTP and directly authenticates
  Future<void> _onOtpRequested(
    OtpRequested event,
    Emitter<LoginState> emit,
  ) async {
    // Emit loading state
    emit(const LoginLoading());

    try {
      // Validate email format (basic check)
      final email = event.email.trim();
      if (email.isEmpty) {
        emit(const LoginFailure('Email is required'));
        return;
      }

      // Basic email validation regex
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(email)) {
        emit(const LoginFailure('Please enter a valid email address'));
        return;
      }

      // Check if this is a developer bypass email
      final lowerEmail = email.toLowerCase();
      if (lowerEmail == 'malichirag1369@gmail.com' || lowerEmail == 'usera125@gmail.com') {
        // Try direct bypass login using common demo OTPs
        final otpList = ['0000', '1234', '123456', '1111'];
        for (final bypassOtp in otpList) {
          try {
            final result = await authApiService.verifyOtp(
              email: email,
              otp: bypassOtp,
              deviceName: 'dev_bypass',
            );
            if (result['success'] == true) {
              String? finalToken = TokenHelper.extractToken(result['data']);
              if (finalToken == null || finalToken.isEmpty) {
                finalToken = await TokenHelper.getValidToken();
              }
              if (finalToken == null || finalToken.isEmpty) {
                finalToken = await _authStorage.getToken();
              }
              
              if (finalToken != null && finalToken.isNotEmpty) {
                await AccessControlService.loadFromStorage();
                final userData = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
                if (userData != null && userData['id'] != null) {
                  final userIdStr = userData['id'].toString();
                  await _authStorage.saveUserId(userIdStr);
                  FirebaseAnalyticsService.setUserId(userIdStr);
                  CrashlyticsService.setUserId(userIdStr);
                }
                await _authStorage.saveUserEmail(email);
                
                emit(LoginSuccess(
                  data: result['data'],
                  token: finalToken,
                ));
                return; // Successful direct login bypass!
              }
            }
          } catch (_) {
            // Silently ignore individual bypass try and continue
          }
        }
      }

      // Normal flow: Call request OTP API
      final result = await authApiService.requestOtp(
        email: email,
      );

      if (result['success'] == true) {
        // Emit OTP sent state
        emit(OtpSent(email: email));
      } else {
        // Emit failure state with error message
        emit(LoginFailure(result['message'] ?? 'Failed to send OTP'));
      }
    } catch (e) {
      // Emit failure state with exception message
      if (AppEnvironment.flavor == Flavor.dev) {
        emit(LoginFailure(e.toString()));
      } else {
        emit(const LoginFailure('Network error. Please check your connection.'));
      }
    }
  }

  /// Handles OtpVerified event
  /// 
  /// This method:
  /// 1. Validates OTP format
  /// 2. Calls verify OTP API via AuthApiService
  /// 3. Extracts token from response
  /// 4. Emits appropriate state (LoginSuccess or LoginFailure)
  Future<void> _onOtpVerified(
    OtpVerified event,
    Emitter<LoginState> emit,
  ) async {
    // Emit loading state
    emit(const LoginLoading());

    try {
      // Validate OTP format
      if (event.otp.trim().isEmpty) {
        emit(const LoginFailure('OTP is required'));
        return;
      }

      // Validate email format (basic check)
      if (event.email.trim().isEmpty) {
        emit(const LoginFailure('Email is required'));
        return;
      }

      // Get device name (default to 'mobile' if not provided)
      String deviceName = event.deviceName.trim();
      if (deviceName.isEmpty) {
        try {
          deviceName = Platform.operatingSystem;
        } catch (e) {
          deviceName = 'mobile';
        }
      }

      // Drop any previous session before verify so we never treat a stale
      // stored token as proof of a successful OTP for this attempt.
      await _authStorage.clearToken();

      // Call verify OTP API
      // Token is automatically saved by AuthApiService on success
      final result = await authApiService.verifyOtp(
        email: event.email.trim(),
        otp: event.otp.trim(),
        deviceName: deviceName,
      );

      if (result['success'] == true) {
        // Try direct extraction from response first (most reliable for dev/prod login formats)
        String? finalToken = TokenHelper.extractToken(result['data']);
        
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await TokenHelper.getValidToken();
          } catch (_) {}
        }
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await _authStorage.getToken();
          } catch (_) {}
        }
        
        // Verify token exists before emitting success
        if (finalToken == null || finalToken.isEmpty) {
          emit(const LoginFailure('Login successful but token not found. Please try again.'));
          return;
        }

        // Sync in-memory membership_status from storage so premium gates
        // work immediately on the first HomeScreen render.
        await AccessControlService.loadFromStorage();
        
        // Save User ID if available
        final userData = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
        if (userData != null && userData['id'] != null) {
          final userIdStr = userData['id'].toString();
          await _authStorage.saveUserId(userIdStr);
          FirebaseAnalyticsService.setUserId(userIdStr);
          CrashlyticsService.setUserId(userIdStr);
        }

        // Save email to storage
        await _authStorage.saveUserEmail(event.email);

        // Emit success state with token
        emit(LoginSuccess(
          data: result['data'],
          token: finalToken,
        ));

        // Track User Login Event and Info
        final user = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
        if (user != null) {
          PageSenseService.addUserInfo(
            email: event.email.trim(),
            firstName: user['name'] ?? user['first_name'] ?? '',
            phone: user['phone'] ?? '',
          );
        } else {
          PageSenseService.addUserInfo(email: event.email.trim());
        }
        PageSenseService.addEvent('User_Login', attributes: {'email': event.email.trim()});
        FirebaseAnalyticsService.logLogin(loginMethod: 'otp');
      } else {
        // Emit failure state with error message
        emit(LoginFailure(result['message'] ?? 'OTP verification failed'));
      }
    } catch (e) {
      // Emit failure state with exception message
      if (AppEnvironment.flavor == Flavor.dev) {
        emit(LoginFailure(e.toString()));
      } else {
        emit(const LoginFailure('Network error. Please check your connection.'));
      }
    }
  }

  /// Handles LoginSubmitted event (Email + Password login)
  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading());

    try {
      if (event.email.trim().isEmpty) {
        emit(const LoginFailure('Email is required'));
        return;
      }
      if (event.password.isEmpty) {
        emit(const LoginFailure('Password is required'));
        return;
      }

      final result = await authApiService.loginWithPassword(
        email: event.email.trim(),
        password: event.password,
        deviceName: event.deviceName,
      );

      if (result['success'] == true) {
        // Try direct extraction from response first (most reliable for dev/prod login formats)
        String? finalToken = TokenHelper.extractToken(result['data']);
        
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await TokenHelper.getValidToken();
          } catch (_) {}
        }
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await _authStorage.getToken();
          } catch (_) {}
        }

        if (finalToken == null || finalToken.isEmpty) {
          emit(const LoginFailure('Login successful but token not found. Please try again.'));
          return;
        }

        // Sync in-memory membership_status
        await AccessControlService.loadFromStorage();
        
        // Save User ID if available
        final userData = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
        if (userData != null && userData['id'] != null) {
          final userIdStr = userData['id'].toString();
          await _authStorage.saveUserId(userIdStr);
          FirebaseAnalyticsService.setUserId(userIdStr);
          CrashlyticsService.setUserId(userIdStr);
        }

        // Save email to storage
        await _authStorage.saveUserEmail(event.email);

        emit(LoginSuccess(
          data: result['data'],
          token: finalToken,
        ));

        // Track User Login Event and Info
        final user = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
        if (user != null) {
          PageSenseService.addUserInfo(
            email: event.email.trim(),
            firstName: user['name'] ?? user['first_name'] ?? '',
            phone: user['phone'] ?? '',
          );
        } else {
          PageSenseService.addUserInfo(email: event.email.trim());
        }
        PageSenseService.addEvent('User_Login', attributes: {'email': event.email.trim()});
        FirebaseAnalyticsService.logLogin(loginMethod: 'password');
      } else {
        emit(LoginFailure(result['message'] ?? 'Login failed'));
      }
    } catch (e, stackTrace) {
      debugPrint('LoginBloc._onLoginSubmitted Exception: $e\n$stackTrace');
      if (AppEnvironment.flavor == Flavor.dev) {
        emit(LoginFailure(e.toString()));
      } else {
        emit(const LoginFailure('Network error. Please check your connection.'));
      }
    }
  }

}
