import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/profile/presentation/utils/profile_completeness_calculator.dart';

/// Personal profile completion prompt shown in the timeline.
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
    return profile == null
        ? 0
        : ProfileCompletenessCalculator.calculate(
            profile!,
          ).overallPercentage.clamp(0, 100);
  }

  String get _nextStep {
    if (missingFields != null && missingFields!.isNotEmpty) {
      return 'Add ${missingFields!.first}';
    }
    final p = profile;
    if (p == null) return 'Upload your short';
    bool empty(String? value) => value == null || value.trim().isEmpty;

    // Prefer useful, specific next steps so the card feels actionable.
    if (empty(p.profileVideoUrl) && empty(p.profileVideoId)) {
      return 'Upload your short';
    }
    if (empty(p.experienceSummary)) return 'Add your professional summary';
    if (empty(p.profilePhotoUrl)) return 'Add your profile photo';
    if (empty(p.designation)) return 'Add your job title';
    if (empty(p.companyName)) return 'Add your company';
    if (p.skills.isEmpty) return 'Add your skills';
    if (p.interests.isEmpty) return 'Add your interests';
    if (p.iCanHelpWith.isEmpty) return 'Add how you can help';
    if (p.iAmLookingFor.isEmpty) return 'Add what you’re looking for';
    if (empty(p.socialLinks?.linkedin)) return 'Add your LinkedIn';
    return 'Add more profile details';
  }

  void _handleTap(BuildContext context) {
    if (onCompleteTap != null) {
      onCompleteTap!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.editProfileOverview);
    }
  }

  void _handleNextStepTap(BuildContext context) {
    final p = profile;
    if (p == null) {
      Navigator.of(context).pushNamed(AppRoutes.editMediaPortfolio);
      return;
    }
    if (p != null &&
        (p.profileVideoUrl == null || p.profileVideoUrl!.trim().isEmpty) &&
        (p.profileVideoId == null || p.profileVideoId!.trim().isEmpty)) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.editMediaPortfolio, arguments: p);
      return;
    }
    if (p != null &&
        (p.experienceSummary == null || p.experienceSummary!.trim().isEmpty)) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.editProfessionalJourney, arguments: p);
      return;
    }
    if (p.interests.isEmpty) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.editInterestsGoals, arguments: p);
      return;
    }
    _handleTap(context);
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
    final foreground = isDark
        ? AppColor.darkTextPrimary
        : const Color(0xFF111827);
    final photoUrl = profile?.profilePhotoUrl;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/logo/logo-full.png',
                width: 112,
                height: 20,
                alignment: Alignment.centerLeft,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 330;
              final photoSize = compact ? 104.0 : 124.0;
              return Row(
                children: [
                  SizedBox(
                    width: photoSize,
                    height: photoSize,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          width: photoSize,
                          height: photoSize,
                          child: CircularProgressIndicator(
                            value: percent / 100,
                            strokeWidth: 7,
                            strokeCap: StrokeCap.round,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF1684F8),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: ClipOval(
                            child:
                                photoUrl != null && photoUrl.trim().isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: MediaUrlUtils.resolve(photoUrl),
                                    width: photoSize - 20,
                                    height: photoSize - 20,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, _, _) =>
                                        _photoPlaceholder(photoSize - 20),
                                  )
                                : _photoPlaceholder(photoSize - 20),
                          ),
                        ),
                        Positioned(
                          bottom: -3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1677F2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Text(
                              '$percent%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: photoSize - 4,
                    color: isDark
                        ? AppColor.darkBorder
                        : const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Your profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: compact ? 17 : 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _handleNextStepTap(context),
                            borderRadius: BorderRadius.circular(9),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE7E2),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    color: Color(0xFFFF5948),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _nextStep,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF20243A),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 38,
                          child: ElevatedButton(
                            onPressed: () => _handleTap(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1677F2),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Complete profile',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: compact ? 11 : 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 19,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _photoPlaceholder(double size) => Container(
    width: size,
    height: size,
    color: const Color(0xFFEAF2FC),
    alignment: Alignment.center,
    child: Icon(
      Icons.person_rounded,
      color: AppColor.primaryBlue,
      size: size * 0.52,
    ),
  );
}
