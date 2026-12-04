import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/widgets/change_primary_contact_sheet.dart';

/// Prompts the user inside the Home tab if either their primary phone number
/// or primary email address was not verified during onboarding.
class CompleteContactPrompt {
  const CompleteContactPrompt._();

  static bool _shownThisSession = false;

  static bool isMissingPhone(ProfileEntity p) =>
      (p.phone ?? '').trim().isEmpty;

  static bool isMissingEmail(ProfileEntity p) =>
      (p.email ?? '').trim().isEmpty;

  static String _snoozeKey(String userId) =>
      'contact_prompt_snooze_until_$userId';

  static Future<bool> maybeShow(BuildContext context) async {
    if (_shownThisSession) return false;

    final bloc = context.read<ProfileBloc>();
    ProfileEntity? profile = bloc.state.profile;
    if (profile == null) {
      try {
        profile = await bloc.stream
            .map((s) => s.profile)
            .firstWhere((p) => p != null)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        return false;
      }
    }
    if (profile == null || !context.mounted) return false;

    final missingPhone = isMissingPhone(profile);
    final missingEmail = isMissingEmail(profile);
    if (!missingPhone && !missingEmail) return false;

    final store = HiveCacheStore();
    if (!kDebugMode) {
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

    final type = missingPhone
        ? PrimaryContactChangeType.phone
        : PrimaryContactChangeType.email;

    final verifyNow = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ContactPromptSheet(isPhone: missingPhone),
    );

    if (verifyNow == true && context.mounted) {
      await ChangePrimaryContactSheet.show(
        context,
        type: type,
        currentValue: '',
      );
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

class _ContactPromptSheet extends StatelessWidget {
  final bool isPhone;

  const _ContactPromptSheet({required this.isPhone});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final primary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).padding.bottom + 20,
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
                color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isPhone
                      ? Icons.phone_android_rounded
                      : Icons.mark_email_unread_outlined,
                  color: AppColor.primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPhone
                          ? 'Verify your mobile number'
                          : 'Verify your email address',
                      style: AppTypography.titleMedium.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPhone
                          ? 'Add your WhatsApp number for quick login and peer connections.'
                          : 'Add your email address for important alerts and account recovery.',
                      style: AppTypography.bodySmall.copyWith(
                        color: secondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryPillButton(
            label: isPhone ? 'Verify Mobile Number' : 'Verify Email',
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Later',
                style: AppTypography.bodyMedium.copyWith(
                  color: secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
