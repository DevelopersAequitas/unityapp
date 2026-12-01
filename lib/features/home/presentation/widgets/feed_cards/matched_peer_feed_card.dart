import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

/// Style 1: Community Spotlight Post format for Suggested Peer Match.
/// Uses the app's brand red-blue gradient for the primary CTA button.
class MatchedPeerFeedCard extends StatelessWidget {
  final PeerEntity? peer;
  final String? peerId;
  final String? name;
  final String? designation;
  final String? companyName;
  final String? city;
  final String? category;
  final int? impactScore;
  final bool? isVerified;
  final bool? isPro;
  final String? profilePhotoUrl;
  final String? matchReason;
  final VoidCallback? onViewProfile;
  final VoidCallback? onConnect;
  final VoidCallback? onDismiss;

  const MatchedPeerFeedCard({
    super.key,
    this.peer,
    this.peerId,
    this.name,
    this.designation,
    this.companyName,
    this.city,
    this.category,
    this.impactScore,
    this.isVerified,
    this.isPro,
    this.profilePhotoUrl,
    this.matchReason,
    this.onViewProfile,
    this.onConnect,
    this.onDismiss,
  });

  String get _resolvedId => peerId ?? peer?.id ?? '';
  String get _resolvedName =>
      name ?? peer?.displayName ?? peer?.firstName ?? 'Fellow Peer';
  String get _resolvedDesignation => designation ?? peer?.designation ?? '';
  String get _resolvedCompany => companyName ?? peer?.companyName ?? '';
  String get _resolvedCity => city ?? peer?.city ?? '';

  int? get _resolvedImpactScore => impactScore ?? peer?.lifeImpactedCount;
  bool get _resolvedIsPro => isPro ?? peer?.isPro ?? false;

  String? get _resolvedPhotoUrl {
    final photo = profilePhotoUrl ?? peer?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  void _handleViewProfile(BuildContext context) {
    if (onViewProfile != null) {
      onViewProfile!();
    } else if (_resolvedId.isNotEmpty) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.peerProfile, arguments: _resolvedId);
    } else {
      Navigator.of(context).pushNamed(AppRoutes.peers);
    }
  }

  void _handleConnect(BuildContext context) {
    if (onConnect != null) {
      onConnect!();
    } else {
      AppSnackBar.showSuccess(
        context,
        'Connection request sent to $_resolvedName',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedId.isEmpty &&
        peer == null &&
        (name == null || name!.isEmpty)) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final pName = _resolvedName;
    final pCompany = _resolvedCompany;
    final pCity = _resolvedCity;
    final photoUrl = _resolvedPhotoUrl;

    String companyDisplay = '';
    if (pCompany.isNotEmpty) {
      final cleanComp = pCompany.trim();
      if (cleanComp.toLowerCase().startsWith('member at ')) {
        companyDisplay = cleanComp.substring(10).trim();
      } else if (cleanComp.toLowerCase().startsWith('member ')) {
        companyDisplay = cleanComp.substring(7).trim();
      } else {
        companyDisplay = cleanComp;
      }
    } else if (_resolvedDesignation.isNotEmpty) {
      final cleanDes = _resolvedDesignation.trim();
      if (cleanDes.toLowerCase().startsWith('member at ')) {
        companyDisplay = cleanDes.substring(10).trim();
      } else if (cleanDes.toLowerCase() != 'member') {
        companyDisplay = cleanDes;
      }
    }

    final locationIntro = pCity.isNotEmpty
        ? 'Connect with verified peers in $pCity to expand your business network.'
        : 'Connect with verified peers to expand your business network.';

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
                  // ── Post Card Header (Community Spotlight) ──
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColor.secondaryBlue.withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColor.secondaryBlue,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Suggested Peer',
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: primaryTextColor,
                              ),
                            ),
                            Text(
                              'Recommended Connection',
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
                    locationIntro,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? AppColor.darkTextPrimary
                          : AppColor.lightTextPrimary,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Inner Embedded Peer Box ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleViewProfile(context),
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
                        child: Row(
                          children: [
                            // Avatar (48x48)
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColor.secondaryBlue.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                              child: ClipOval(
                                child: photoUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: photoUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) =>
                                            _buildInitials(pName),
                                      )
                                    : _buildInitials(pName),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Peer Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          pName,
                                          style: AppTypography.titleSmall
                                              .copyWith(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: primaryTextColor,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (_resolvedIsPro) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: AppColor.brandGradient,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: const Text(
                                            'PRO',
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (_resolvedImpactScore != null &&
                                          _resolvedImpactScore! > 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColor.primaryBlue
                                                .withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                            border: Border.all(
                                              color: AppColor.primaryBlue
                                                  .withValues(alpha: 0.25),
                                              width: 0.7,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.person_rounded,
                                                size: 10,
                                                color: AppColor.primaryBlue,
                                              ),
                                              const SizedBox(width: 2.5),
                                              Text(
                                                '$_resolvedImpactScore',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColor.primaryBlue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),

                                  // Row 2: City below name
                                  if (pCity.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_rounded,
                                          size: 10.5,
                                          color: secondaryTextColor,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            pCity,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: secondaryTextColor,
                                              fontWeight: FontWeight.w400,
                                              height: 1.2,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Row 3: Company below city
                                  if (companyDisplay.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.business_center_rounded,
                                          size: 10.5,
                                          color: secondaryTextColor,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            companyDisplay,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: secondaryTextColor,
                                              fontWeight: FontWeight.w400,
                                              height: 1.2,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13,
                              color: AppColor.secondaryBlue,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Action Buttons Bar with Brand Red-Blue Gradient ──
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _handleViewProfile(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            foregroundColor: primaryTextColor,
                            side: BorderSide(
                              color: isDark
                                  ? AppColor.darkBorder
                                  : AppColor.lightBorder,
                              width: 0.9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'View Profile',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MatchedPeerConnectButton(
                          onConnect: () => _handleConnect(context),
                        ),
                      ),
                    ],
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
    final letter = clean.isNotEmpty ? clean[0].toUpperCase() : 'P';
    return Center(
      child: Text(
        letter,
        style: const TextStyle(
          color: AppColor.secondaryBlue,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _MatchedPeerConnectButton extends StatefulWidget {
  final VoidCallback onConnect;

  const _MatchedPeerConnectButton({required this.onConnect});

  @override
  State<_MatchedPeerConnectButton> createState() =>
      _MatchedPeerConnectButtonState();
}

class _MatchedPeerConnectButtonState extends State<_MatchedPeerConnectButton> {
  bool _isRequested = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        gradient: _isRequested ? null : AppColor.brandGradient,
        color: _isRequested ? const Color(0xFFE2E8F0) : null,
        borderRadius: BorderRadius.circular(8),
        boxShadow: _isRequested
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF1D4ED8).withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isRequested
              ? null
              : () {
                  setState(() => _isRequested = true);
                  widget.onConnect();
                },
          borderRadius: BorderRadius.circular(8),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isRequested
                      ? Icons.check_rounded
                      : Icons.person_add_rounded,
                  color: _isRequested ? const Color(0xFF475569) : Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 5),
                Text(
                  _isRequested ? 'Requested' : 'Connect',
                  style: TextStyle(
                    color: _isRequested
                        ? const Color(0xFF475569)
                        : Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
