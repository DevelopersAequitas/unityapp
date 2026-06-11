import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/auth/auth_state.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/utils/notification_badge_helper.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final StorageService storageService;

  AuthBloc({required this.storageService}) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoggedIn>(_onAuthLoggedIn);
    on<AuthLoggedOut>(_onAuthLoggedOut);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final isLoggedIn = await storageService.isLoggedIn();
      if (isLoggedIn) {
        final token = await storageService.getToken();
        if (token != null && token.isNotEmpty) {
          emit(AuthAuthenticated(token));
        } else {
          emit(const AuthUnauthenticated());
        }
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (e) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onAuthLoggedIn(
    AuthLoggedIn event,
    Emitter<AuthState> emit,
  ) async {
    await storageService.saveToken(event.token);
    emit(AuthAuthenticated(event.token));

    // Register push token with backend after successful login
    PushNotificationService.instance.sendTokenToBackendIfLoggedIn();
  }

  Future<void> _onAuthLoggedOut(
    AuthLoggedOut event,
    Emitter<AuthState> emit,
  ) async {
    await storageService.clearAuth();
    await AccessControlService.clear();
    await NotificationBadgeHelper.clearBadge();
    emit(const AuthUnauthenticated());
  }
}

