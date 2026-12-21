import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// The title of Connect with People, with a Close button.
class SmartConnectHeader extends StatelessWidget {
  const SmartConnectHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connect with People',
                  style: AppTypography.titleLarge.copyWith(
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  'Scan a QR code or business card.',
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Close',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.close, size: 24, color: p.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
