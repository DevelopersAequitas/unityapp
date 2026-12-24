import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_state.dart';
import 'home_metric_images.dart';

class HomeMetricCards extends StatelessWidget {
  const HomeMetricCards({super.key});

  static String _formatNumber(int number) {
    if (number >= 1000000000000000) {
      final val = (number / 1000000000000000).toStringAsFixed(1);
      return '${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}Q';
    }
    if (number >= 1000000000000) {
      final val = (number / 1000000000000).toStringAsFixed(1);
      return '${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}T';
    }
    if (number >= 1000000000) {
      final val = (number / 1000000000).toStringAsFixed(1);
      return '${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}B';
    }
    if (number >= 1000000) {
      final val = (number / 1000000).toStringAsFixed(1);
      return '${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}M';
    }
    if (number >= 1000) {
      final val = (number / 1000).toStringAsFixed(1);
      return '${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}K';
    }
    return number.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        return BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final profile = profileState.profile;
            final user = authState.user;

            final lifeImpacted =
                profile?.lifeImpactedCount ?? user?.lifeImpactedCount ?? 0;
            final coins = (profile != null && profile.coinsBalance > 0)
                ? profile.coinsBalance
                : (user?.coinsBalance ?? profile?.coinsBalance ?? 0);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: _PhonePeStyleMetricCard(
                      count: '$lifeImpacted',
                      subtitle: 'Lives Impacted',
                      assetImage: 'assets/images/life_impact_3d.png',
                      memoryBytes: HomeMetricImages.lifeImpactBytes,
                      isDark: isDark,
                      bgGradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFE11D48), Color(0xFFBE123C)],
                      ),
                      borderColor: const Color(0xFFE11D48),
                      arrowBgColor: Colors.white,
                      arrowColor: const Color(0xFFE11D48),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.impactLeaderboard,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PhonePeStyleMetricCard(
                      count: _formatNumber(coins),
                      subtitle: 'Coins Balance',
                      assetImage: 'assets/images/coins_stack_3d.png',
                      memoryBytes: HomeMetricImages.coinsStackBytes,
                      isDark: isDark,
                      bgGradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                      ),
                      borderColor: const Color(0xFF1D4ED8),
                      arrowBgColor: Colors.white,
                      arrowColor: const Color(0xFF1D4ED8),
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.leaderboard);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PhonePeStyleMetricCard extends StatelessWidget {
  final String count;
  final String subtitle;
  final String assetImage;
  final Uint8List memoryBytes;
  final bool isDark;
  final Gradient bgGradient;
  final Color borderColor;
  final Color arrowBgColor;
  final Color arrowColor;
  final VoidCallback onTap;

  const _PhonePeStyleMetricCard({
    required this.count,
    required this.subtitle,
    required this.assetImage,
    required this.memoryBytes,
    required this.isDark,
    required this.bgGradient,
    required this.borderColor,
    required this.arrowBgColor,
    required this.arrowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: arrowColor.withValues(alpha: isDark ? 0.35 : 0.22),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: arrowColor.withValues(alpha: 0.08),
          highlightColor: arrowColor.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Count Number
                      Text(
                        count,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Subtitle (Lives Impacted / Coins Balance)
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Image.asset(
                  assetImage,
                  width: 56,
                  height: 56,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.memory(
                      memoryBytes,
                      width: 56,
                      height: 56,
                      fit: BoxFit.contain,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
