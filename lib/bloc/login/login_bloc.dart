import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/utils/token_helper.dart';

/// LoginBloc - Business Logic Component for Login
/// 
/// Handles login business logic and state management.
/// 
/// Flow:
/// 1. Receives LoginSubmitted event with email and password
/// 2. Emits LoginLoading state
/// 3. Calls AuthApiService.login()
/// 4. On success: Emits LoginSuccess with token
/// 5. On failure: Emits LoginFailure with error message
/// 
/// Token Handling:
/// - Token is automatically saved by AuthApiService on successful login
/// - Token is stored in SharedPreferences via AuthStorage
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthApiService authApiService;
  final AuthStorage _authStorage = AuthStorage();

  LoginBloc({required this.authApiService}) : super(const LoginInitial()) {
    // Register event handler
    on<LoginSubmitted>(_onLoginSubmitted);
  }

  /// Handles LoginSubmitted event
  /// 
  /// This method:
  /// 1. Validates password length (minimum 6 characters)
  /// 2. Calls login API via AuthApiService
  /// 3. Extracts token from response
  /// 4. Emits appropriate state (LoginSuccess or LoginFailure)
  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    // Emit loading state
    emit(const LoginLoading());

    try {
      // Validate password length
      if (event.password.length < 6) {
        emit(const LoginFailure('Password must be at least 6 characters'));
        return;
      }

      // Validate email format (basic check)
      if (event.email.trim().isEmpty) {
        emit(const LoginFailure('Email is required'));
        return;
      }

      // Call login API
      // Token is automatically saved by AuthApiService on success
      final result = await authApiService.login(
        email: event.email.trim(),
        password: event.password,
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
        
        // Emit success state with token
        emit(LoginSuccess(
          data: result['data'],
          token: finalToken,
        ));
      } else {
        // Emit failure state with error message
        emit(LoginFailure(result['message'] ?? 'Login failed'));
      }
    } catch (e) {
      // Emit failure state with exception message
      emit(LoginFailure(e.toString()));
    }
  }

}

