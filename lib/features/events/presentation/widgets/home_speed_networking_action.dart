import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

/// Looks like the card's button; the whole card handles the tap.
class HomeSpeedNetworkingAction extends StatelessWidget {
  const HomeSpeedNetworkingAction({
    super.key,
    required this.label,
    required this.isLive,
  });

  final String label;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final color = isLive ? AppColor.primaryBlue : AppColor.white;
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isLive ? AppColor.white : null,
        gradient: isLive ? null : AppColor.brandGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppTypography.labelMedium.copyWith(color: color)),
          const SizedBox(width: 4),
          Icon(Icons.arrow_forward_rounded, size: 20, color: color),
        ],
      ),
    );
  }
}
