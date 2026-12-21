import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity_app/core/models/country_entity.dart';
import 'package:unity_app/core/network/api_exception.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../country_code_sheet.dart';
import '../existing_account_dialog.dart';

enum RegContactMode { phone, email }

class RegStepMobile extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final String countryCode;
  final ValueChanged<String> onCountryCodeChanged;
  final VoidCallback onNext;
  final bool isLoading;
  final RegContactMode mode;
  final bool allowEmailSwitch;
  final VoidCallback? onToggleMode;
  final VoidCallback? onSkip;

  /// The invite code. It arrives filled in from an invite link, and the
  /// member can type or change it. Leave null to hide the field.
  final TextEditingController? referralController;

  const RegStepMobile({
    super.key,
    required this.phoneController,
    required this.emailController,
    required this.countryCode,
    required this.onCountryCodeChanged,
    required this.onNext,
    this.isLoading = false,
    this.mode = RegContactMode.phone,
    this.allowEmailSwitch = false,
    this.onToggleMode,
    this.onSkip,
    this.referralController,
  });

  static String extractErrorMessage(Object error) {
    String? fromMap(dynamic data) {
      if (data is! Map) return null;
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            final msg = value.first.toString().trim();
            if (msg.isNotEmpty) return msg;
          } else if (value != null) {
            final msg = value.toString().trim();
            if (msg.isNotEmpty) return msg;
          }
        }
      }
      final msg = (data['message'] ?? data['error'])?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
      return null;
    }

    if (error is DioException) {
      final inner = error.error;
      if (inner is ApiException) {
        final mapMsg = fromMap(inner.data);
        if (mapMsg != null) return mapMsg;
        if (inner.message.trim().isNotEmpty) return inner.message.trim();
      }
      final responseMsg = fromMap(error.response?.data);
      if (responseMsg != null) return responseMsg;
    } else if (error is ApiException) {
      final mapMsg = fromMap(error.data);
      if (mapMsg != null) return mapMsg;
      if (error.message.trim().isNotEmpty) return error.message.trim();
    }

    final raw = error.toString().replaceFirst('Exception:', '').trim();
    if (raw.isNotEmpty && !raw.startsWith('DioException')) {
      return raw;
    }
    return 'Failed to send OTP. Please try again.';
  }

  static bool isAlreadyInUseError(Object error, String message) {
    final lower = message.toLowerCase();
    final hasConflictStatus =
        (error is DioException &&
            (error.response?.statusCode == 409 ||
                (error.error is ApiException &&
                    (error.error as ApiException).statusCode == 409))) ||
        (error is ApiException && error.statusCode == 409);

    return hasConflictStatus ||
        lower.contains('already') ||
        lower.contains('in use') ||
        lower.contains('exists') ||
        lower.contains('registered');
  }

  static Map<dynamic, dynamic>? _extractResponseMap(Object error) {
    if (error is DioException) {
      final inner = error.error;
      if (inner is ApiException && inner.data is Map) {
        return inner.data as Map;
      }
      if (error.response?.data is Map) {
        return error.response!.data as Map;
      }
    } else if (error is ApiException && error.data is Map) {
      return error.data as Map;
    }
    return null;
  }

  static Future<void> handleOtpRequestError(
    BuildContext context, {
    required Object error,
    required String phoneDigits,
    required String countryCode,
    String? email,
  }) async {
    final msg = extractErrorMessage(error);
    if (!isAlreadyInUseError(error, msg)) {
      AppSnackBar.showError(context, msg);
      return;
    }

    final dataMap = _extractResponseMap(error);
    final conflictField = dataMap?['conflict_field']?.toString().trim();
    final rawExisting = dataMap?['existing_user'];

    final isEmailConflict =
        conflictField == 'email' ||
        (conflictField == null &&
            msg.toLowerCase().contains('email') &&
            (email ?? '').trim().isNotEmpty);

    final ExistingAccountInfo account;
    if (rawExisting is Map) {
      account = ExistingAccountInfo.fromMap(
        rawExisting,
        conflictField: conflictField,
      );
    } else {
      final cleanCode = countryCode.startsWith('+')
          ? countryCode
          : '+$countryCode';
      account = ExistingAccountInfo(
        phone: phoneDigits.isNotEmpty ? '$cleanCode $phoneDigits'.trim() : '',
        email: (email ?? '').trim(),
        conflictField: isEmailConflict ? 'email' : 'phone',
      );
    }

    final shouldLogin = await ExistingAccountDialog.show(
      context,
      message: msg,
      account: account,
    );

    if (shouldLogin == true && context.mounted) {
      final cleanEmail = (email ?? '').trim();
      final args = isEmailConflict && cleanEmail.isNotEmpty
          ? <String, dynamic>{'email': cleanEmail, 'autoSendOtp': true}
          : <String, dynamic>{
              'phone': phoneDigits,
              'countryCode': countryCode,
              'autoSendOtp': true,
            };

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => route.isFirst,
        arguments: args,
      );
    }
  }

  Future<void> _pickCountry(BuildContext context) async {
    final selected = await CountryCodeSheet.show(context, countryCode);
    if (selected != null) {
      onCountryCodeChanged(selected.dialCode);
    }
  }

  String _getFlag(String code) {
    try {
      final found = CountryCodeSheet.fallbackCountries.firstWhere(
        (c) => c.dialCode == code,
        orElse: () =>
            const CountryEntity(name: '', code: '', dialCode: '', flag: '🌐'),
      );
      return found.flag.isNotEmpty ? found.flag : '🌐';
    } catch (_) {
      return '🌐';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final isEmailMode = mode == RegContactMode.email;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          isEmailMode
              ? "What's your email address?"
              : "What's your mobile number?",
          style: AppTypography.titleLarge.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEmailMode
              ? 'We will send a quick verification code to confirm your email.'
              : 'We will send a quick WhatsApp confirmation code to verify your phone.',
          style: AppTypography.bodySmall.copyWith(
            color: textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 24),
        if (isEmailMode)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColor.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
              ),
            ),
            child: TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!isLoading) onNext();
              },
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Email address',
                icon: Icon(Icons.mail_outline_rounded, size: 20),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColor.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pickCountry(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _getFlag(countryCode),
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          countryCode,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w500,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 1,
                  height: 20,
                  color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(15),
                    ],
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Mobile number',
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (allowEmailSwitch && onToggleMode != null) ...[
          const SizedBox(height: 10),
          Center(
            child: Text(
              'or',
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: isLoading ? null : onToggleMode,
              style: OutlinedButton.styleFrom(
                foregroundColor: textPrimary,
                minimumSize: const Size(0, 48),
                textStyle: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(
                isEmailMode ? 'Continue with  number' : 'Continue with email',
              ),
            ),
          ),
        ],
        if (referralController != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColor.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
              ),
            ),
            child: TextField(
              controller: referralController,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                LengthLimitingTextInputFormatter(24),
              ],
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Invite code (optional)',
                icon: Icon(Icons.card_giftcard_outlined, size: 20),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: AppColor.success,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isEmailMode
                    ? 'By tapping Next, you agree to receive a verification code on your email.'
                    : 'By tapping Next, you agree to receive verification messages via WhatsApp or email.',
                style: AppTypography.bodySmall.copyWith(
                  color: textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        PrimaryPillButton(
          label: 'Next',
          isLoading: isLoading,
          onPressed: isLoading ? null : onNext,
          showArrow: true,
        ),
        if (onSkip != null) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: isLoading ? null : onSkip,
              child: Text(
                'Skip for now',
                style: AppTypography.bodySmall.copyWith(
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
