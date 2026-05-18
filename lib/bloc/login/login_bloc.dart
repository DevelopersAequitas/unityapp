import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/utils/token_helper.dart';
import 'package:unity/services/page_sense_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/crashlytics_service.dart';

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
      if (event.email.trim().isEmpty) {
        emit(const LoginFailure('Email is required'));
        return;
      }

      // Basic email validation regex
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(event.email.trim())) {
        emit(const LoginFailure('Please enter a valid email address'));
        return;
      }

      // Demo/Test Mode: For usera125@gmail.com, request OTP then verify with demo OTP
      // This ensures we get a REAL token that works with backend API
      // Handle email with or without trailing space
      final trimmedEmail = event.email.trim().toLowerCase();
      if (trimmedEmail == 'usera125@gmail.com') {
        String deviceName = 'mobile';
        try {
          deviceName = Platform.operatingSystem;
        } catch (e) {
          deviceName = 'mobile';
        }

        // First, silently request OTP to generate OTP on backend
        // This might be needed for the backend to accept verification
        try {
          await authApiService.requestOtp(email: trimmedEmail);
          // Small delay to ensure OTP is generated on backend
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (e) {
          // Continue even if request OTP fails
        }

        // Now verify with demo OTPs to get real token
        // verifyOtp will try multiple demo OTPs and get real token from backend
        final result = await authApiService.verifyOtp(
          email: trimmedEmail,
          otp: '0000', // Will try multiple demo OTPs in service
          deviceName: deviceName,
        );

        // Get the real token from storage
        String? finalToken;
        try {
          await Future.delayed(const Duration(milliseconds: 300));
          finalToken = await TokenHelper.getValidToken();
        } catch (e) {
          finalToken = TokenHelper.extractToken(result['data']);
        }
        
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await _authStorage.getToken();
          } catch (e) {
            // Ignore error
          }
        }
        
        // Only proceed if we have a real token (not demo token)
        // If verifyOtp returned success, it means we got a real token
        if (result['success'] == true && finalToken != null && finalToken.isNotEmpty && !finalToken.startsWith('demo_token')) {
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

          emit(LoginSuccess(
            data: result['data'] ?? {'user': {'email': trimmedEmail}},
            token: finalToken,
          ));

          // Track User Login Event and Info for demo user
          final user = result['data']?['user'] ?? result['data']?['data']?['user'] ?? result['data']?['data'];
          if (user != null) {
            PageSenseService.addUserInfo(
              email: trimmedEmail,
              firstName: user['name'] ?? user['first_name'] ?? 'Demo User',
              phone: user['phone'],
            );
          } else {
            PageSenseService.addUserInfo(email: trimmedEmail);
          }
          PageSenseService.addEvent('User_Login', attributes: {'email': trimmedEmail});
          FirebaseAnalyticsService.logLogin(loginMethod: 'otp_demo');
        } else {
          // If we couldn't get real token, emit failure
          emit(const LoginFailure('Unable to authenticate demo account. Please contact support.'));
        }
        return;
      }

      // Normal flow: Call request OTP API
      final result = await authApiService.requestOtp(
        email: event.email.trim(),
      );

      if (result['success'] == true) {
        // Emit OTP sent state
        emit(OtpSent(email: event.email.trim()));
      } else {
        // Emit failure state with error message
        emit(LoginFailure(result['message'] ?? 'Failed to send OTP'));
      }
    } catch (e) {
      // Emit failure state with exception message
      emit(LoginFailure('Network error. Please check your connection.'));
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
        // Get token from AuthStorage (AuthApiService already saved it)
        // This is more reliable than extracting from response
        String? finalToken;
        try {
          // Wait a moment to ensure token is saved
          await Future.delayed(const Duration(milliseconds: 200));
          finalToken = await TokenHelper.getValidToken();
        } catch (e) {
          // If that fails, try direct extraction
          finalToken = TokenHelper.extractToken(result['data']);
        }
        
        // If still no token, try to get it directly from storage
        if (finalToken == null || finalToken.isEmpty) {
          try {
            finalToken = await _authStorage.getToken();
          } catch (e) {
            // Ignore error
          }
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
      emit(LoginFailure('Network error. Please check your connection.'));
    }
  }

}
