import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../screens/peers_asks_hub_screen.dart';

class HomeAskFlowsSection extends StatelessWidget {
  const HomeAskFlowsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final titleColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final subtitleColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Top Header Bar ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'What do you need right now?',
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Collaborations · Referrals · Get Help',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── 3 Side-by-Side Flow Tiles ──────────────────────────────────
            Row(
              children: [
                // 1. Collaborations
                Expanded(
                  child: _CompactFlowTile(
                    title: 'Collaborations',
                    subtitle: 'Partners & JV',
                    imageAsset: 'assets/icons-svg/collaboration_2d.svg',
                    icon: Icons.handshake_rounded,
                    accentColor: const Color(0xFF0E7A68),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PeersAsksHubScreen(
                          flowCode: 'collaboration',
                          flowTitle: 'Collaboration Asks',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // 2. Referrals
                Expanded(
                  child: _CompactFlowTile(
                    title: 'Referrals',
                    subtitle: 'Introductions',
                    imageAsset: 'assets/icons-svg/referral_2d.svg',
                    icon: Icons.share_location_rounded,
                    accentColor: const Color(0xFF1D4ED8),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PeersAsksHubScreen(
                          flowCode: 'referral',
                          flowTitle: 'Referral Asks',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // 3. Get Help
                Expanded(
                  child: _CompactFlowTile(
                    title: 'Get Help',
                    subtitle: 'Advice & Tasks',
                    imageAsset: 'assets/icons-svg/get_help_2d.svg',
                    icon: Icons.support_agent_rounded,
                    accentColor: const Color(0xFF7C3AED),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PeersAsksHubScreen(
                          flowCode: 'help',
                          flowTitle: 'Get Help Asks',
                        ),
                      ),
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

class _CompactFlowTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? imageAsset;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _CompactFlowTile({
    required this.title,
    required this.subtitle,
    this.imageAsset,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Clean, modern elevated surface with subtle category accent tint
    final tileBg = isDark
        ? const Color(0xFF1E2433)
        : accentColor.withValues(alpha: 0.045);

    final borderColor = isDark
        ? accentColor.withValues(alpha: 0.22)
        : accentColor.withValues(alpha: 0.16);

    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : const Color(0xFF1E293B);

    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : const Color(0xFF64748B);

    return Container(
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : accentColor.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: accentColor.withValues(alpha: 0.12),
          highlightColor: accentColor.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (imageAsset != null)
                  imageAsset!.toLowerCase().endsWith('.svg')
                      ? SvgPicture.asset(
                          imageAsset!,
                          width: 42,
                          height: 42,
                          fit: BoxFit.contain,
                        )
                      : Image.asset(
                          imageAsset!,
                          width: 42,
                          height: 42,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(icon, size: 20, color: accentColor),
                            ),
                          ),
                        )
                else
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(icon, size: 20, color: accentColor),
                    ),
                  ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
