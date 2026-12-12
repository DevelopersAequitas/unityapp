import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';

class PaywallGateHelper {
  PaywallGateHelper._();

  static bool isPro(BuildContext context) {
    try {
      return context.read<ProfileBloc>().state.profile?.isPro ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Client-side pre-blocking is disabled per the Activity Restrictions spec:
  /// the Laravel backend is the sole gatekeeper (`403 ACTIVITY_LIMIT_REACHED` /
  /// `ACTIVITY_PREMIUM_ONLY`), handled globally by `ActivityLimitsService` which
  /// navigates to `AppRoutes.membershipPaywall` (offer flow if eligible, else
  /// normal paywall).
  static bool checkPro(BuildContext context, {String? message}) => true;
}
