import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// WelcomeCreativeCard — Premium, tier-aware welcome visual shown when
/// a user upgrades from Free Peer to Unity Peer or Chartered Peer.
///
/// Each tier has its own distinct gradient, accent colours and badge style
/// to make the upgrade feel special and differentiated.
class WelcomeCreativeCard extends StatelessWidget {
  final String memberName;
  final String membershipTier;
  final String? avatarUrl;
  final String? designation;
  final String? companyName;

  const WelcomeCreativeCard({
    super.key,
    required this.memberName,
    required this.membershipTier,
    this.avatarUrl,
    this.designation,
    this.companyName,
  });

  // ── Tier-aware theme helpers ──────────────────────────────────────

  bool get _isChartered => membershipTier.toLowerCase().contains('charter');

  /// Gradient colours per tier.
  List<Color> get _gradientColors => _isChartered 
      ? const [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)]
      : const [Color(0xFF0D3157), Color(0xFF0047AB), Color(0xFF1A6DD4)];

  /// Shadow colour per tier.
  Color get _shadowColor => _isChartered
      ? const Color(0xFF0F3460).withValues(alpha: 0.45)
      : AppColor.primary.withValues(alpha: 0.35);

  /// Accent / badge colour per tier.
  Color get _accentColor =>
      _isChartered ? const Color(0xFFD4AF37) : Colors.white;

  /// Avatar ring colour.
  Color get _avatarRingColor => _isChartered
      ? const Color(0xFFD4AF37).withValues(alpha: 0.8)
      : Colors.white.withValues(alpha: 0.6);

  /// Verified icon colour.
  Color get _verifiedColor =>
      _isChartered ? const Color(0xFFD4AF37) : const Color(0xFF60A5FA);

  // ── Build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradientColors,
        ),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative shapes
          ..._buildDecorativeElements(),
          // Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // _buildTopBranding(),
                // const SizedBox(height: 6),
                _buildDividerLine(),
                const SizedBox(height: 18),
                _buildWelcomeText(),
                const SizedBox(height: 24),
                _buildMemberAvatar(),
                const SizedBox(height: 16),
                _buildMemberInfo(),
                const SizedBox(height: 20),
                _buildMembershipBadge(),
                const SizedBox(height: 22),
                _buildCommunityMessage(),
                const SizedBox(height: 18),
                _buildBottomTagline(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Decorative elements ───────────────────────────────────────────

  List<Widget> _buildDecorativeElements() {
    final baseAlpha = _isChartered ? 0.08 : 0.06;
    final accentAlpha = _isChartered ? 0.06 : 0.04;
    final decorColor = _isChartered ? const Color(0xFFD4AF37) : Colors.white;

    return [
      // Large top-right circle
      Positioned(
        top: -40,
        right: -40,
        child: _decorCircle(140, decorColor.withValues(alpha: baseAlpha)),
      ),
      // Large bottom-left circle
      Positioned(
        bottom: -50,
        left: -50,
        child: _decorCircle(180, decorColor.withValues(alpha: accentAlpha)),
      ),
      // Small accent circle – top left
      Positioned(
        top: 50,
        left: -25,
        child: _decorCircle(70, decorColor.withValues(alpha: baseAlpha * 0.7)),
      ),
      // Small accent circle – bottom right
      Positioned(
        bottom: 90,
        right: -18,
        child: _decorCircle(55, decorColor.withValues(alpha: baseAlpha)),
      ),
      // Chartered-only: subtle golden shimmer stripe
      if (_isChartered)
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            width: 180,
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFD4AF37).withValues(alpha: 0.3),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
    ];
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  // ── Top branding ──────────────────────────────────────────────────

  Widget _buildTopBranding() {
    return Image.asset(
      AppAssets.peersGlobalLogo,
      height: 32,
      fit: BoxFit.contain,
      color: Colors.white.withValues(alpha: 0.85),
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  Widget _buildDividerLine() {
    return Container(
      width: 48,
      height: 2,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1),
        color: _accentColor.withValues(alpha: _isChartered ? 0.5 : 0.25),
      ),
    );
  }

  // ── Welcome headline ─────────────────────────────────────────────

  Widget _buildWelcomeText() {
    return Column(
      children: [
        Text(_isChartered ? '🏆' : '🎉', style: TextStyle(fontSize: 22.sp)),
        const SizedBox(height: 10),
        Text(
          _isChartered
              ? 'Welcome to the\nChartered Circle!'
              : 'Welcome to the\nPeers Community!',
          textAlign: TextAlign.center,
          style: AppTypography.headingLarge.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isChartered
              ? 'An exclusive league of trusted leaders'
              : 'Your journey of growth starts here',
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.white.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ── Member avatar ─────────────────────────────────────────────────

  Widget _buildMemberAvatar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _avatarRingColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: (_isChartered ? const Color(0xFFD4AF37) : Colors.white)
                .withValues(alpha: 0.15),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 40,
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        backgroundImage: (avatarUrl != null && avatarUrl!.startsWith('http'))
            ? NetworkImage(avatarUrl!)
            : null,
        child: (avatarUrl == null || !avatarUrl!.startsWith('http'))
            ? Text(
                memberName.isNotEmpty ? memberName[0].toUpperCase() : 'P',
                style: AppTypography.headingLarge.copyWith(
                  color: Colors.white,
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w700,
                ),
              )
            : null,
      ),
    );
  }

  // ── Member name & designation ────────────────────────────────────

  Widget _buildMemberInfo() {
    return Column(
      children: [
        Text(
          memberName,
          textAlign: TextAlign.center,
          style: AppTypography.title.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14.sp,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (designation != null && designation!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            companyName != null && companyName!.isNotEmpty
                ? '$designation at $companyName'
                : designation!,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.65),
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  // ── Membership tier badge ─────────────────────────────────────────

  Widget _buildMembershipBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        gradient: _isChartered
            ? LinearGradient(
                colors: [
                  const Color(0xFFD4AF37).withValues(alpha: 0.25),
                  const Color(0xFFD4AF37).withValues(alpha: 0.10),
                ],
              )
            : null,
        color: _isChartered ? null : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: _isChartered
              ? const Color(0xFFD4AF37).withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, color: _verifiedColor, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              membershipTier,
              style: AppTypography.label.copyWith(
                color: _isChartered ? const Color(0xFFD4AF37) : Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ── Community quote ───────────────────────────────────────────────

  Widget _buildCommunityMessage() {
    final message = _isChartered
        ? '"Leadership isn\'t about being in charge.\nIt\'s about taking care of those in your charge."'
        : '"We believe in the power of trusted relationships.\nWelcome aboard — collaborative growth starts now."';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: (_isChartered ? const Color(0xFFD4AF37) : Colors.white)
            .withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (_isChartered ? const Color(0xFFD4AF37) : Colors.white)
              .withValues(alpha: 0.1),
        ),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTypography.bodySmall.copyWith(
          color: Colors.white.withValues(alpha: 0.8),
          fontStyle: FontStyle.italic,
          height: 1.6,
        ),
      ),
    );
  }

  // ── Bottom tagline ────────────────────────────────────────────────

  Widget _buildBottomTagline() {
    final lineColor = _isChartered
        ? const Color(0xFFD4AF37).withValues(alpha: 0.35)
        : Colors.white.withValues(alpha: 0.25);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.transparent, lineColor]),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'PEERS GLOBAL',
          style: AppTypography.captionSmall.copyWith(
            color: Colors.white.withValues(alpha: 0.5),
            fontWeight: FontWeight.w700,
            letterSpacing: 2.0,
            fontSize: 8.sp,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 36,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [lineColor, Colors.transparent]),
          ),
        ),
      ],
    );
  }
}
