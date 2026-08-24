import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:unity/theme/color/app_color.dart';

/// MaintenanceIllustration - Plays the Mobile App Maintenance Lottie animation
class MaintenanceIllustration extends StatelessWidget {
  final double size;

  const MaintenanceIllustration({
    super.key,
    this.size = 220,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Lottie.asset(
          'assets/animations/Mobile App Maintenance.json',
          fit: BoxFit.contain,
          repeat: true,
          errorBuilder: (context, error, stackTrace) {
            return _buildFallbackIcon();
          },
        ),
      ),
    );
  }

  Widget _buildFallbackIcon() {
    return Center(
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColor.primary,
              AppColor.primaryDark,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          Icons.engineering_rounded,
          size: 44,
          color: Colors.white,
        ),
      ),
    );
  }
}
