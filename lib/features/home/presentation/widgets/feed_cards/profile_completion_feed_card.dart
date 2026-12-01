import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/profile/presentation/utils/profile_completeness_calculator.dart';

/// Style 1: Community Spotlight Post format for Profile Completeness Nudge.
/// Uses the app's brand red-blue gradient for both the progress bar and the CTA button.
class ProfileCompletionFeedCard extends StatelessWidget {
  final ProfileEntity? profile;
  final int? completionPercentage;
  final List<String>? missingFields;
  final VoidCallback? onCompleteTap;
  final VoidCallback? onDismiss;

  const ProfileCompletionFeedCard({
    super.key,
    this.profile,
    this.completionPercentage,
    this.missingFields,
    this.onCompleteTap,
    this.onDismiss,
  });

  int get _resolvedPercentage {
    if (completionPercentage != null) {
      return completionPercentage!.clamp(0, 100);
    }
    if (profile != null) {
      final res = ProfileCompletenessCalculator.calculate(profile!);
      return res.overallPercentage.clamp(0, 100);
    }
    return 0;
  }

  List<String> get _resolvedMissingSections {
    if (missingFields != null && missingFields!.isNotEmpty) {
      return missingFields!;
    }
    final missing = <String>[];
    if (profile != null) {
      final c = ProfileCompletenessCalculator.calculate(profile!);
      if (c.personalPercentage < 100) missing.add('Personal Info');
      if (c.businessPercentage < 100) missing.add('Business Details');
      if (c.professionalPercentage < 100) missing.add('Professional Journey');
      if (c.interestsPercentage < 100) missing.add('Interests & Goals');
      if (c.socialPercentage < 100) missing.add('Social Links');
      if (c.mediaPercentage < 100) missing.add('Media Portfolio');
    }
    return missing;
  }

  void _handleTap(BuildContext context) {
    if (onCompleteTap != null) {
      onCompleteTap!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.editProfileOverview);
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = _resolvedPercentage;
    if ((profile == null && completionPercentage == null) ||
        percent >= 100 ||
        percent <= 0) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final missing = _resolvedMissingSections;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Eye-Catching Red-Blue Brand Gradient Accent Strip ──
            Container(
              height: 3,
              width: double.infinity,
              decoration: const BoxDecoration(gradient: AppColor.brandGradient),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Post Card Header (Profile Nudge) ──
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColor.brandGradient,
                        ),
                        padding: const EdgeInsets.all(2),
                        child: ClipOval(
                          child:
                              (profile?.profilePhotoUrl != null &&
                                  profile!.profilePhotoUrl!.isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: MediaUrlUtils.resolve(
                                    profile!.profilePhotoUrl!,
                                  ),
                                  fit: BoxFit.cover,
                                  errorWidget: (_, _, _) => const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (profile?.displayName != null &&
                                      profile!.displayName.trim().isNotEmpty)
                                  ? profile!.displayName
                                  : 'Complete Your Profile',
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              (profile?.companyName != null &&
                                      profile!.companyName!.trim().isNotEmpty)
                                  ? profile!.companyName!
                                  : 'PeersGlobal Member',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: secondaryTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (onDismiss != null)
                        GestureDetector(
                          onTap: onDismiss,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: secondaryTextColor,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Post Body Text ──
                  // Text(
                  //   'Boost your PeersGlobal visibility — complete your profile to get matched faster.',
                  //   style: TextStyle(
                  //     fontSize: 12.5,
                  //     color: isDark
                  //         ? AppColor.darkTextPrimary
                  //         : AppColor.lightTextPrimary,
                  //     height: 1.35,
                  //   ),
                  // ),
                  const SizedBox(height: 12),

                  // ── Inner Embedded Box (Progress & Missing Sections) ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleTap(context),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColor.darkSurfaceSubtle
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? AppColor.darkBorder
                                : AppColor.lightBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Your Profile Completeness',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: primaryTextColor,
                                  ),
                                ),
                                Text(
                                  '$percent%',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE11D48),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // Gradient Progress Track
                            Container(
                              height: 7,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: (percent / 100).clamp(0.06, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: AppColor.brandGradient,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              missing.isNotEmpty
                                  ? 'Add ${missing.take(2).join(' & ')} to complete your profile.'
                                  : 'Update your details to keep your profile complete.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Action Button with Brand Red-Blue Gradient ──
                  Container(
                    width: double.infinity,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: AppColor.brandGradient,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF1D4ED8,
                          ).withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _handleTap(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Complete Profile',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
