import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cache/app_cache_keys.dart';
import '../cache/hive_cache_store.dart';
import '../network/dio_client.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../features/profile/presentation/bloc/profile_event.dart';
import 'paywall_gate_helper.dart';

class FirstRegistrationPaywallManager {
  FirstRegistrationPaywallManager._();

  static bool _pendingPaywallPresentation = false;
  static bool _hasPresentedInCurrentProcess = false;

  /// Triggered at the end of the onboarding flow to signal that a brand-new
  /// account registration has completed and requires one-time paywall display.
  static void markNewRegistrationCompleted() {
    _pendingPaywallPresentation = true;
  }

  /// Determines if the one-time post-registration paywall should be displayed.
  /// Strictly false for returning users, app restarts, session refresh, or existing Pro members.
  static Future<bool> shouldPresentPaywall(BuildContext context) async {
    if (_hasPresentedInCurrentProcess) return false;
    if (!_pendingPaywallPresentation) {
      // Not flagged locally (e.g. other signup path / app restarted right
      // after registering): let the server decide.
      try {
        final should = await AuthRemoteDataSourceImpl(
          dioClient: DioClient(),
        ).checkFirstRegistrationPaywallStatus();
        if (!should) return false;
        _pendingPaywallPresentation = true;
      } catch (_) {
        return false;
      }
      if (!context.mounted) return false;
    }

    // If user is already Pro, never display paywall
    if (PaywallGateHelper.isPro(context)) {
      _pendingPaywallPresentation = false;
      return false;
    }

    String? userId = _currentUserId(context);
    if (userId == null || userId.isEmpty) {
      // Right after registration the profile may still be loading.
      try {
        final bloc = context.read<ProfileBloc>();
        bloc.add(const ProfileFetchRequested());
        final profile = await bloc.stream
            .map((s) => s.profile)
            .firstWhere((p) => p != null)
            .timeout(const Duration(seconds: 5));
        userId = profile?.id ?? profile?.userId;
      } catch (_) {}
      if (!context.mounted) return false;
      userId ??= _currentUserId(context);
    }
    if (userId == null || userId.isEmpty) return false;

    final store = HiveCacheStore();
    final cacheKey = 'has_shown_first_reg_paywall_$userId';
    final alreadyShown = await store.get<bool>(AppCacheBoxes.authBox, cacheKey);
    if (alreadyShown == true) {
      _pendingPaywallPresentation = false;
      return false;
    }

    return true;
  }

  static String? _currentUserId(BuildContext context) {
    String? userId;
    try {
      final profile = context.read<ProfileBloc>().state.profile;
      userId = profile?.id ?? profile?.userId;
    } catch (_) {}
    if (userId == null || userId.isEmpty) {
      try {
        userId = context.read<AuthBloc>().state.user?.id;
      } catch (_) {}
    }
    return userId;
  }

  /// Marks the paywall as presented locally and on the server.
  static Future<void> markPaywallPresented(BuildContext context) async {
    _hasPresentedInCurrentProcess = true;
    _pendingPaywallPresentation = false;

    String? userId;
    try {
      final profile = context.read<ProfileBloc>().state.profile;
      userId = profile?.id ?? profile?.userId;
    } catch (_) {}
    if (userId == null || userId.isEmpty) {
      try {
        userId = context.read<AuthBloc>().state.user?.id;
      } catch (_) {}
    }
    if (userId != null && userId.isNotEmpty) {
      final store = HiveCacheStore();
      final cacheKey = 'has_shown_first_reg_paywall_$userId';
      await store.set(AppCacheBoxes.authBox, cacheKey, true);
    }

    try {
      final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
      await remoteDataSource.markFirstRegistrationPaywallPresented();
    } catch (_) {}
  }
}
