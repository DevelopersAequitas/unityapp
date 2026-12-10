import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_environment.dart';
import '../../../../core/services/app_update_service.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/services/location_sync_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/user_activity_service.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/services/user_presence_service.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../speed_networking/services/speed_collaboration_live_notification_service.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/get_cached_auth_usecase.dart';
import '../../domain/usecases/login_with_password_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/request_otp_usecase.dart';
import '../../domain/usecases/request_whatsapp_otp_usecase.dart';
import '../../domain/usecases/validate_session_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';
import '../../domain/usecases/verify_whatsapp_otp_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final RequestOtpUseCase requestOtpUseCase;
  final RequestWhatsappOtpUseCase requestWhatsappOtpUseCase;
  final VerifyOtpUseCase verifyOtpUseCase;
  final VerifyWhatsappOtpUseCase verifyWhatsappOtpUseCase;
  final LoginWithPasswordUseCase loginWithPasswordUseCase;
  final GetCachedAuthUseCase getCachedAuthUseCase;
  final LogoutUseCase logoutUseCase;
  final ValidateSessionUseCase validateSessionUseCase;

  AuthBloc({
    required this.requestOtpUseCase,
    required this.requestWhatsappOtpUseCase,
    required this.verifyOtpUseCase,
    required this.verifyWhatsappOtpUseCase,
    required this.loginWithPasswordUseCase,
    required this.getCachedAuthUseCase,
    required this.logoutUseCase,
    required this.validateSessionUseCase,
  }) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthRequestOtpSubmitted>(_onRequestOtpSubmitted);
    on<AuthVerifyOtpSubmitted>(_onVerifyOtpSubmitted);
    on<AuthLoginWithPasswordSubmitted>(_onLoginWithPasswordSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthResetState>(_onResetState);
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final cached = await getCachedAuthUseCase();
      final hasToken =
          cached.token != null && cached.token!.token.isNotEmpty;

      if (hasToken) {
        // Validate active session against server
        final isValid = await validateSessionUseCase();
        if (!isValid) {
          debugPrint('🔒 [AUTH] Token expired or account deleted. Routing to login.');
          await logoutUseCase.clearExpiredSession();
          AppEnvironment.resetToDefault();
          UserPresenceService.instance.markOfflineAndStop();
          emit(const AuthUnauthenticated(wasSessionExpired: true));
          return;
        }

        final user = cached.user ??
            UserEntity(
              id: 'usr_active',
              email: '',
              name: 'Member',
            );

        debugPrint('\n====================================================');
        debugPrint('🔑 [AUTH] ACTIVE SESSION TOKEN:');
        debugPrint('Bearer ${cached.token}');
        debugPrint('====================================================\n');
        AppEnvironment.adjustEnvironmentForIdentifier(
          user.email,
          phone: user.phone,
        );
        UserPresenceService.instance.markOnlineAndStart();
        LocationSyncService.instance.syncLocationIfPermitted();
        AppUpdateService.instance.syncMobileVersion();
        PushNotificationService.instance.updateFcmTokenOnRestartOrLogin();
        emit(AuthAuthenticated(user: user, token: cached.token!));
      } else {
        AppEnvironment.resetToDefault();
        UserPresenceService.instance.markOfflineAndStop();
        emit(const AuthUnauthenticated());
      }
    } catch (_) {
      AppEnvironment.resetToDefault();
      UserPresenceService.instance.markOfflineAndStop();
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onRequestOtpSubmitted(
    AuthRequestOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final cleanInput = event.identifier.trim();
    final isWhatsapp = event.channel == 'whatsapp';

    if (isWhatsapp) {
      if (cleanInput.isEmpty || cleanInput.length < 5) {
        emit(const AuthError('Please enter a valid phone number.'));
        return;
      }
    } else {
      if (cleanInput.isEmpty || !cleanInput.contains('@')) {
        emit(const AuthError('Please enter a valid email address.'));
        return;
      }
    }

    // Auto-adjust environment for dev accounts / phone numbers
    AppEnvironment.adjustEnvironmentForIdentifier(cleanInput);

    emit(const AuthLoading(message: 'Sending OTP...'));
    try {
      if (isWhatsapp) {
        await requestWhatsappOtpUseCase(cleanInput);
      } else {
        await requestOtpUseCase(cleanInput);
      }
      final dest = isWhatsapp ? 'WhatsApp' : 'email';
      emit(
        AuthOtpSentSuccess(
          identifier: cleanInput,
          channel: event.channel,
          message: 'OTP sent to your $dest.',
        ),
      );
    } catch (e, stackTrace) {
      final msg = AppErrorHandler.toUserFriendlyMessage(e, stackTrace);
      emit(AuthError(msg));
    }
  }

  Future<void> _onVerifyOtpSubmitted(
    AuthVerifyOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final cleanOtp = event.otp.trim();
    if (cleanOtp.length < 4) {
      emit(const AuthError('Please enter the 4-digit verification code.'));
      return;
    }

    // Auto-adjust environment for dev accounts / phone numbers
    AppEnvironment.adjustEnvironmentForIdentifier(event.identifier);

    emit(const AuthLoading(message: 'Verifying code...'));
    try {
      final result = event.channel == 'whatsapp'
          ? await verifyWhatsappOtpUseCase(
              phone: event.identifier.trim(),
              otp: cleanOtp,
              deviceName: event.deviceName,
            )
          : await verifyOtpUseCase(
              email: event.identifier.trim(),
              otp: cleanOtp,
              deviceName: event.deviceName,
            );
      AppEnvironment.adjustEnvironmentForIdentifier(
        result.user.email.isNotEmpty ? result.user.email : event.identifier,
        phone: result.user.phone ?? event.identifier,
      );
      UserPresenceService.instance.markOnlineAndStart();
      LocationSyncService.instance.syncLocationIfPermitted();
      AppUpdateService.instance.syncMobileVersion();
      PushNotificationService.instance.updateFcmTokenOnRestartOrLogin();
      UserActivityService.instance.logLogin(
        authMethod: event.channel == 'whatsapp' ? 'whatsapp_otp' : 'email_otp',
        userId: result.user.id,
      );
      emit(AuthVerifySuccess(user: result.user, token: result.token));
      ActivityLimitsService.instance.refresh();
    } catch (e, stackTrace) {
      final msg = AppErrorHandler.toUserFriendlyMessage(e, stackTrace);
      UserActivityService.instance.log(
        activityType: 'failed_login',
        action: 'auth.login.failed',
        description: msg,
        module: 'auth',
        status: 'failed',
      );
      emit(AuthError(msg));
    }
  }

  Future<void> _onLoginWithPasswordSubmitted(
    AuthLoginWithPasswordSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final cleanEmail = event.email.trim();
    final cleanPassword = event.password;

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      emit(const AuthError('Please enter a valid email address.'));
      return;
    }

    if (cleanPassword.isEmpty) {
      emit(const AuthError('Please enter your password.'));
      return;
    }

    // Auto-adjust environment for dev accounts
    AppEnvironment.adjustEnvironmentForIdentifier(cleanEmail);

    emit(const AuthLoading(message: 'Signing in...'));
    try {
      final result = await loginWithPasswordUseCase(
        email: cleanEmail,
        password: cleanPassword,
        deviceName: event.deviceName,
      );
      AppEnvironment.adjustEnvironmentForIdentifier(
        result.user.email.isNotEmpty ? result.user.email : cleanEmail,
        phone: result.user.phone,
      );
      UserPresenceService.instance.markOnlineAndStart();
      LocationSyncService.instance.syncLocationIfPermitted();
      AppUpdateService.instance.syncMobileVersion();
      PushNotificationService.instance.updateFcmTokenOnRestartOrLogin();
      UserActivityService.instance.logLogin(
        authMethod: event.channel == 'whatsapp' ? 'whatsapp_otp' : 'email_otp',
        userId: result.user.id,
      );
      emit(AuthVerifySuccess(user: result.user, token: result.token));
      ActivityLimitsService.instance.refresh();
    } catch (e, stackTrace) {
      final msg = AppErrorHandler.toUserFriendlyMessage(e, stackTrace);
      UserActivityService.instance.log(
        activityType: 'failed_login',
        action: 'auth.login.failed',
        description: msg,
        module: 'auth',
        status: 'failed',
      );
      emit(AuthError(msg));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Logging out...'));
    try {
      await logoutUseCase();
    } catch (_) {}
    UserActivityService.instance.logLogout();
    AppEnvironment.resetToDefault();
    UserPresenceService.instance.markOfflineAndStop();
    DeepLinkService.instance.clearPendingQueuedEvent();
    SpeedCollaborationLiveNotificationService.instance
        .clearLiveStickyNotification();
    ActivityLimitsService.instance.clear();
    emit(const AuthUnauthenticated());
  }

  void _onResetState(AuthResetState event, Emitter<AuthState> emit) {
    if (state is! AuthAuthenticated && state is! AuthVerifySuccess) {
      AppEnvironment.resetToDefault();
    }
    emit(const AuthInitial());
  }
}
