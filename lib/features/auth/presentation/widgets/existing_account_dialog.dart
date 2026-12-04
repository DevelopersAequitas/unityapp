import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../data/models/user_model.dart';

class ExistingAccountInfo {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatar;
  final String companyName;
  final String designation;
  final String city;
  final bool isVerified;
  final String? conflictField;

  const ExistingAccountInfo({
    this.id = '',
    this.name = '',
    this.email = '',
    this.phone = '',
    this.avatar,
    this.companyName = '',
    this.designation = '',
    this.city = '',
    this.isVerified = false,
    this.conflictField,
  });

  factory ExistingAccountInfo.fromMap(
    Map<dynamic, dynamic> json, {
    String? conflictField,
  }) {
    final firstName = (json['first_name'] ?? '').toString().trim();
    final lastName = (json['last_name'] ?? '').toString().trim();
    final rawName = (json['name'] ?? json['full_name'] ?? '').toString().trim();
    final resolvedName = rawName.isNotEmpty
        ? rawName
        : '$firstName $lastName'.trim();

    return ExistingAccountInfo(
      id: (json['id'] ?? '').toString().trim(),
      name: resolvedName,
      email: (json['email'] ?? '').toString().trim(),
      phone: (json['phone'] ?? json['mobile'] ?? '').toString().trim(),
      avatar: (json['avatar'] ?? json['avatar_url'] ?? json['photo_url'])
          ?.toString()
          .trim(),
      companyName: (json['company_name'] ?? json['company'] ?? '')
          .toString()
          .trim(),
      designation: (json['designation'] ?? '').toString().trim(),
      city: (json['city'] ?? json['location'] ?? '').toString().trim(),
      isVerified: json['is_verified'] == true || json['is_verified'] == 1,
      conflictField: conflictField,
    );
  }

  factory ExistingAccountInfo.fromUserModel(UserModel user) {
    final resolvedName = (user.name ?? '').trim().isNotEmpty
        ? user.name!.trim()
        : ((user.displayName ?? '').trim().isNotEmpty
              ? user.displayName!.trim()
              : '${user.firstName ?? ''} ${user.lastName ?? ''}'.trim());
    return ExistingAccountInfo(
      id: user.id,
      name: resolvedName,
      email: user.email.trim(),
      phone: (user.phone ?? '').trim(),
      avatar: user.avatarUrl?.trim(),
      conflictField: user.email.trim().isNotEmpty ? 'email' : 'phone',
    );
  }

  bool get hasDisplayDetails =>
      name.isNotEmpty ||
      email.isNotEmpty ||
      phone.isNotEmpty ||
      companyName.isNotEmpty;
}

class ExistingAccountDialog extends StatelessWidget {
  final String message;
  final ExistingAccountInfo account;
  final String cancelLabel;
  final String loginLabel;

  const ExistingAccountDialog({
    super.key,
    required this.message,
    required this.account,
    this.cancelLabel = 'Cancel',
    this.loginLabel = 'Login',
  });

  static Future<bool?> show(
    BuildContext context, {
    required String message,
    required ExistingAccountInfo account,
    String cancelLabel = 'Cancel',
    String loginLabel = 'Login',
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExistingAccountDialog(
        message: message,
        account: account,
        cancelLabel: cancelLabel,
        loginLabel: loginLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final subtleBg =
        isDark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceSubtle;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    final roleCompany = [
      if (account.designation.isNotEmpty) account.designation,
      if (account.companyName.isNotEmpty) account.companyName,
    ].join(' • ');

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColor.primaryBlue.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_search_rounded,
                    color: AppColor.primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Account Already Exists',
                    style: AppTypography.titleMedium.copyWith(
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: textSecondary,
                height: 1.4,
              ),
            ),
            if (account.hasDisplayDetails) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: subtleBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    AppAvatar(
                      imageUrl: account.avatar,
                      name: account.name.isNotEmpty ? account.name : 'Peer',
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  account.name.isNotEmpty
                                      ? account.name
                                      : 'Peers Member',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleSmall.copyWith(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (account.isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: AppColor.primaryBlue,
                                ),
                              ],
                            ],
                          ),
                          if (roleCompany.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              roleCompany,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (account.city.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 12,
                                  color: textSecondary,
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    account.city,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (account.phone.isNotEmpty ||
                              account.email.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (account.phone.isNotEmpty) account.phone,
                                if (account.email.isNotEmpty) account.email,
                              ].join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.primaryBlue,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Would you like to log in with this account?',
              style: AppTypography.bodySmall.copyWith(
                color: textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    cancelLabel,
                    style: AppTypography.bodyMedium.copyWith(
                      color: textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    loginLabel,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
