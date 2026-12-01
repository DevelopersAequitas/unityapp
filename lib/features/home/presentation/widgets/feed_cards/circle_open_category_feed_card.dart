import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/circles/domain/entities/circle_entity.dart';

/// Style 1: Community Spotlight Post format for Circle Vacancy & Join Match.
/// Uses the app's brand red-blue gradient for the primary action button.
class CircleOpenCategoryFeedCard extends StatelessWidget {
  final CircleEntity? circle;
  final String? circleName;
  final String? categoryName;
  final String? circlePhotoUrl;
  final bool isUserMember;
  final bool? isUserCategoryMatch;
  final String? unjoinedCircleId;
  final VoidCallback? onJoinTap;
  final VoidCallback? onReferTap;
  final VoidCallback? onDismiss;

  const CircleOpenCategoryFeedCard({
    super.key,
    this.circle,
    this.circleName,
    this.categoryName,
    this.circlePhotoUrl,
    this.isUserMember = false,
    this.isUserCategoryMatch = true,
    this.unjoinedCircleId,
    this.onJoinTap,
    this.onReferTap,
    this.onDismiss,
  });


  String get _resolvedCircleName {
    if (circleName != null && circleName!.isNotEmpty) return circleName!;
    if (circle != null && circle!.name.isNotEmpty) return circle!.name;
    return '';
  }

  String get _resolvedCategoryName {
    if (categoryName != null && categoryName!.isNotEmpty) return categoryName!;
    if (circle != null &&
        circle!.category != null &&
        circle!.category!.isNotEmpty) {
      return circle!.category!;
    }
    return '';
  }

  String? get _resolvedPhotoUrl {
    final photo = circlePhotoUrl ?? circle?.logoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  void _handleRefer(BuildContext context) {
    if (onReferTap != null) {
      onReferTap!();
    } else if (circle != null && circle!.id.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.circleCategories,
        arguments: {
          'circle': circle,
          'initialTab':
              0, // open categories tab so user can select category to refer
        },
      );
    } else {
      Navigator.of(context).pushNamed(AppRoutes.circles, arguments: {'tab': 0});
    }
  }

  void _handleJoin(BuildContext context) {
    if (onJoinTap != null) {
      onJoinTap!();
    } else if (circle != null && circle!.id.isNotEmpty) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.circleDetails, arguments: circle);
    } else if (unjoinedCircleId != null && unjoinedCircleId!.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.circleJoin,
        arguments: {
          'circleId': unjoinedCircleId,
          'defaultSectorName': circleName ?? '',
          'defaultSectorId': unjoinedCircleId,
        },
      );
    } else {
      Navigator.of(context).pushNamed(AppRoutes.circles, arguments: {'tab': 1});
    }
  }

  @override
  Widget build(BuildContext context) {
    final cName = _resolvedCircleName;
    final catName = _resolvedCategoryName;
    if (cName.isEmpty || catName.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final photoUrl = _resolvedPhotoUrl;

    final cleanCat = catName.trim();
    final isGenericCategory =
        cleanCat.isEmpty ||
        cleanCat.toLowerCase() == 'member' ||
        cleanCat.toLowerCase() == 'user' ||
        cleanCat.toLowerCase() == 'peer';
    final hasRealCategory = !isGenericCategory;
    final displayCategory = hasRealCategory ? cleanCat : '';

    final headerTitle = isUserMember ? 'Circle Vacancy' : 'Circle Opportunity';
    final headerSubtitle = isUserMember
        ? (hasRealCategory
              ? 'Open Seat for $displayCategory'
              : 'Refer a Peer to Your Circle')
        : 'Seat Open in $cName';
    final bodyText = isUserMember
        ? (hasRealCategory
              ? 'Your circle has an open seat for $displayCategory. Refer a peer you know to represent this category.'
              : 'Your circle has an open seat vacancy. Refer a peer to join your circle.')
        : (hasRealCategory
              ? 'A seat for $displayCategory is currently open in $cName. Join the circle to represent your category.'
              : 'An open seat matching your industry is available in $cName. Apply to join this circle.');
    final buttonText = isUserMember ? 'Refer a Peer' : 'Join Circle';
    final badgeText = isUserMember ? 'OPEN CATEGORY' : 'CATEGORY AVAILABLE';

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
                  // ── Post Card Header (Circle Opportunity) ──
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(
                            0xFF0D9488,
                          ).withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.pie_chart_outline_rounded,
                          color: Color(0xFF0D9488),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              headerTitle,
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: primaryTextColor,
                              ),
                            ),
                            Text(
                              headerSubtitle,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: secondaryTextColor,
                                fontWeight: FontWeight.w400,
                              ),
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
                  Text(
                    bodyText,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? AppColor.darkTextPrimary
                          : AppColor.lightTextPrimary,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Inner Embedded Box (Circle Details) ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => isUserMember
                          ? _handleRefer(context)
                          : _handleJoin(context),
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
                              children: [
                                // Circle Logo / Icon
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(
                                      0xFF0D9488,
                                    ).withValues(alpha: 0.12),
                                  ),
                                  child: ClipOval(
                                    child: photoUrl != null
                                        ? CachedNetworkImage(
                                            imageUrl: photoUrl,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, _, _) =>
                                                _buildInitials(cName),
                                          )
                                        : _buildInitials(cName),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cName,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: primaryTextColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF0D9488,
                                          ).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0D9488),
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 13,
                                  color: Color(0xFF0D9488),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Vacant Category Name
                            Text(
                              hasRealCategory
                                  ? displayCategory
                                  : 'Open Industry Seat',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: primaryTextColor,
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
                        onTap: () => isUserMember
                            ? _handleRefer(context)
                            : _handleJoin(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isUserMember
                                    ? Icons.person_add_alt_1_rounded
                                    : Icons.how_to_reg_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                buttonText,
                                style: const TextStyle(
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

  Widget _buildInitials(String name) {
    final clean = name.trim();
    final letter = clean.isNotEmpty ? clean[0].toUpperCase() : 'C';
    return Center(
      child: Text(
        letter,
        style: const TextStyle(
          color: Color(0xFF0D9488),
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
