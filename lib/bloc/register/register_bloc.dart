import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/register/register_event.dart';
import 'package:unity/bloc/register/register_state.dart';
import 'package:unity/services/auth_service.dart';

class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  final AuthService authService;

  RegisterBloc({required this.authService}) : super(const RegisterInitial()) {
    on<RegisterSubmitted>(_onRegisterSubmitted);
  }

  // Helper method to extract token from response
  String? _extractToken(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    try {
      // Try to get token from response data structure
      // Based on your API response: data.data.token.access_token
      final responseData = data['data'];
      if (responseData != null && responseData is Map) {
        final tokenData = responseData['token'];
        if (tokenData != null && tokenData is Map) {
          return tokenData['access_token'] as String?;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _onRegisterSubmitted(
    RegisterSubmitted event,
    Emitter<RegisterState> emit,
  ) async {
    emit(const RegisterLoading());

    try {
      // Validate password length
      if (event.password.length < 6) {
        emit(const RegisterFailure('Password must be at least 6 characters'));
        return;
      }

      // Call service to register
      final result = await authService.register(
        firstName: event.firstName,
        lastName: event.lastName,
        email: event.email,
        phone: event.phone,
        companyName: event.companyName,
        designation: event.designation,
        password: event.password,
        passwordConfirmation: event.passwordConfirmation,
      );

      if (result['success'] == true) {
        // Extract token from response
        final token = _extractToken(result['data']);
        emit(RegisterSuccess(data: result, token: token));
      } else {
        emit(RegisterFailure(result['message'] ?? 'Registration failed'));
      }
    } catch (e) {
      emit(RegisterFailure(e.toString()));
    }
  }
}
