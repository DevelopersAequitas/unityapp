import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/profile_settings_tile.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/profile_strength_card.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// A modular settings hub widget that displays the profile strength card
/// and sections of profile/settings actions.
class ProfileSettingsHub extends StatelessWidget {
  final int pct;
  final int personalPct;
  final int businessPct;
  final int interestsPct;
  final int privacyPct;
  final int contactVisibilityPct;
  final VoidCallback onOpenPersonalDetails;
  final VoidCallback onOpenWorkDetails;
  final VoidCallback onOpenManageInterests;
  final VoidCallback onOpenManagePrivacy;
  final VoidCallback onOpenContactVisibility;
  final ValueChanged<String> onLaunchExternalUrl;
  final VoidCallback onLogout;

  const ProfileSettingsHub({
    super.key,
    required this.pct,
    required this.personalPct,
    required this.businessPct,
    required this.interestsPct,
    required this.privacyPct,
    required this.contactVisibilityPct,
    required this.onOpenPersonalDetails,
    required this.onOpenWorkDetails,
    required this.onOpenManageInterests,
    required this.onOpenManagePrivacy,
    required this.onOpenContactVisibility,
    required this.onLaunchExternalUrl,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileStrengthCard(
          completionPercentage: pct,
          personalPct: personalPct,
          businessPct: businessPct,
          interestsPct: interestsPct,
          privacyPct: privacyPct,
        ),
        const SizedBox(height: 16.0),
        _profileSectionTitle('My Profile'),
        const SizedBox(height: 8.0),
        _profileSettingsCard(
          children: [
            ProfileSettingsTile(
              icon: Iconsax.user_edit,
              label: 'My Identity',
              showImportantBadge: false,
              completionPercentage: personalPct,
              onTap: onOpenPersonalDetails,
            ),
            ProfileSettingsTile(
              icon: Iconsax.briefcase,
              label: ' Business Info',
              showImportantBadge: false,
              completionPercentage: businessPct,
              onTap: onOpenWorkDetails,
            ),
          ],
        ),
        const SizedBox(height: 16.0),
        _profileSettingsCard(
          children: [
            ProfileSettingsTile(
              icon: Iconsax.diamonds,
              label: 'My Preferences',
              showImportantBadge: false,
              completionPercentage: interestsPct,
              onTap: onOpenManageInterests,
            ),
            ProfileSettingsTile(
              icon: Iconsax.eye_slash,
              label: ' Social Links',
              showImportantBadge: false,
              completionPercentage: privacyPct,
              onTap: onOpenManagePrivacy,
            ),
          ],
        ),
        const SizedBox(height: 20.0),
        _profileSectionTitle('Account Settings'),
        const SizedBox(height: 8.0),
        _profileSettingsCard(
          children: [
            ProfileSettingsTile(
              icon: Iconsax.eye_slash,
              label: 'Contact Visibility',
              showImportantBadge: false,
              onTap: onOpenContactVisibility,
            ),
            ProfileSettingsTile(
              icon: Iconsax.document_text,
              label: 'Terms & Conditions',
              showImportantBadge: false,
              onTap: () => onLaunchExternalUrl(
                'https://peersglobal.com/terms-conditions/',
              ),
            ),
            ProfileSettingsTile(
              icon: Iconsax.shield_tick,
              label: 'Privacy Policy',
              showImportantBadge: false,
              onTap: () => onLaunchExternalUrl(
                'https://peersglobal.com/privacy-policy/',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16.0),
        _profileSettingsCard(
          children: [
            ProfileSettingsTile(
              icon: Iconsax.logout,
              label: 'Logout',
              showImportantBadge: false,
              onTap: onLogout,
            ),
          ],
        ),
      ],
    );
  }

  Widget _profileSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.headingMedium.copyWith(
        color: AppColor.black,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _profileSettingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: AppColor.divider.withValues(alpha: 0.85),
              ),
          ],
        ],
      ),
    );
  }
}
