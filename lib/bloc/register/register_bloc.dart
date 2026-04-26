import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/register/register_event.dart';
import 'package:unity/bloc/register/register_state.dart';
import 'package:unity/services/auth_service.dart';
import 'package:unity/utils/token_helper.dart';

class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  final AuthService authService;

  RegisterBloc({required this.authService}) : super(const RegisterInitial()) {
    on<RegisterSubmitted>(_onRegisterSubmitted);
  }

  // Helper method to extract token from response
  // Uses TokenHelper for consistent token extraction across the app
  String? _extractToken(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    try {
      // Use TokenHelper for consistent token extraction
      // This handles multiple API response formats
      return TokenHelper.extractToken(data);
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
      final pw = event.password?.trim() ?? '';
      final pwc = event.passwordConfirmation?.trim() ?? '';
      if (pw.isNotEmpty) {
        if (pw.length < 6) {
          emit(const RegisterFailure('Password must be at least 6 characters'));
          return;
        }
        if (pwc != pw) {
          emit(const RegisterFailure('Passwords do not match'));
          return;
        }
      }

      // Call service to register
      final result = await authService.register(
        firstName: event.firstName,
        lastName: event.lastName,
        email: event.email,
        phone: event.phone,
        companyName: event.companyName,
        designation: event.designation,
        referralCode: event.referralCode,
        password: pw.isEmpty ? null : pw,
        passwordConfirmation: pw.isEmpty ? null : pwc,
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
