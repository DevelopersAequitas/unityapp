import 'package:flutter/material.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/requirement.dart';
import 'requirement_info_chip.dart';

class RequirementBlockedView extends StatelessWidget {
  const RequirementBlockedView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(title: const Text('Requirement Details')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 64, color: Colors.redAccent),
              const SizedBox(height: 16),
              const Text('Open Requirement Blocked', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Viewing open requirement details is a premium feature. Please upgrade your plan to unlock it.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacement(context, SubscriptionScreen.route()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Upgrade Now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RequirementStatusBadge extends StatelessWidget {
  final Requirement requirement;

  const RequirementStatusBadge({super.key, required this.requirement});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: requirement.isOpen ? AppColor.successLight : AppColor.textTertiary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        requirement.status.toUpperCase(),
        style: AppTypography.labelSmall.semiBold.withColor(
          requirement.isOpen ? AppColor.success : AppColor.textSecondary,
        ),
      ),
    );
  }
}

class RequirementDetailInfoChips extends StatelessWidget {
  final Requirement requirement;

  const RequirementDetailInfoChips({super.key, required this.requirement});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (requirement.category != null)
          RequirementInfoChip(icon: Icons.category, label: requirement.category!, color: AppColor.primary),
        if (requirement.cityName != null)
          RequirementInfoChip(
            icon: Icons.location_on,
            label: '${requirement.cityName}${requirement.regionLabel != null ? ', ${requirement.regionLabel}' : ''}',
            color: AppColor.info,
          ),
      ],
    );
  }
}
