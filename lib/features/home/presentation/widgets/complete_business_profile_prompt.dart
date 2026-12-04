import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';

/// Asks users who signed up with the short single-step form to add their
/// business details (company, designation, category, address) once they are
/// inside the app. Shown at most once per day until the details are added.
class CompleteBusinessProfilePrompt {
  const CompleteBusinessProfilePrompt._();

  static bool _shownThisSession = false;

  /// Set right after a successful signup so the prompt appears immediately
  /// (ignoring the daily snooze).
  static bool showAfterSignup = false;

  static bool isIncomplete(ProfileEntity p) {
    final company = p.companyName?.trim() ?? '';
    final hasCategory = (p.mainBusinessCategoryId != null) ||
        (p.mainBusinessCategory != null &&
            p.mainBusinessCategory!.trim().isNotEmpty) ||
        (p.businessCategory != null &&
            p.businessCategory!.trim().isNotEmpty) ||
        (p.businessSubCategory != null &&
            p.businessSubCategory!.trim().isNotEmpty) ||
        (p.isOtherCategory &&
            (p.otherCategoryName?.trim().isNotEmpty ?? false));
    return company.isEmpty || !hasCategory;
  }

  static String _snoozeKey(String userId) =>
      'business_profile_prompt_snooze_until_$userId';

  static Future<bool> maybeShow(BuildContext context, {bool force = false}) async {
    final fromSignup = showAfterSignup || force;
    showAfterSignup = false;
    if (_shownThisSession && !fromSignup) return false;

    final bloc = context.read<ProfileBloc>();
    ProfileEntity? profile = bloc.state.profile;
    if (profile == null) {
      try {
        profile = await bloc.stream
            .map((s) => s.profile)
            .firstWhere((p) => p != null)
            .timeout(const Duration(seconds: 12));
      } catch (_) {
        return false;
      }
    }
    if (profile == null || !isIncomplete(profile)) return false;
    if (!context.mounted) return false;

    final store = HiveCacheStore();
    if (!fromSignup && !kDebugMode) {
      try {
        final raw = await store.get<String>(
          AppCacheBoxes.authBox,
          _snoozeKey(profile.id),
        );
        final until = raw == null ? null : DateTime.tryParse(raw);
        if (until != null && DateTime.now().isBefore(until)) return false;
      } catch (_) {}
    }

    if (!context.mounted) return false;
    _shownThisSession = true;

    final goNow = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PromptSheet(),
    );

    if (goNow == true) {
      if (context.mounted) {
        await Navigator.of(
          context,
        ).pushNamed(AppRoutes.editBusinessInfo, arguments: profile);
      }
    } else {
      try {
        await store.set(
          AppCacheBoxes.authBox,
          _snoozeKey(profile.id),
          DateTime.now().add(const Duration(days: 1)).toIso8601String(),
        );
      } catch (_) {}
    }
    return true;
  }
}

class _PromptSheet extends StatelessWidget {
  const _PromptSheet();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final primary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: secondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primaryBlue.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.business_center_rounded,
              color: AppColor.primaryBlue,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Complete your business profile',
            style: AppTypography.titleMedium.copyWith(
              color: primary,
              fontWeight: FontWeight.w500,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Please fill in your company name and business category '
            'so peers can find and connect with you. It takes less than a minute.',
            style: AppTypography.bodyMedium.copyWith(color: secondary),
          ),
          const SizedBox(height: 20),
          PrimaryPillButton(
            label: 'Fill company & category',
            showArrow: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(false),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  'Skip for now',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: secondary.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
