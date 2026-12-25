import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/help_support_entity.dart';
import 'help_group.dart';
import 'help_tile.dart';

/// The welcome admins wrote, with the hours the team is there.
class HelpHeader extends StatelessWidget {
  const HelpHeader(this.details, {super.key});
  final HelpSupportEntity details;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final small = AppTypography.bodySmall.copyWith(
      color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
    );
    final hours = [
      details.hoursDays,
      details.hoursTime,
    ].where((part) => part.isNotEmpty).join(' · ');
    return HelpGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HelpIcon('help_support_2d', size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        details.title,
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark
                              ? AppColor.darkTextPrimary
                              : AppColor.lightTextPrimary,
                        ),
                      ),
                    ),
                    if (details.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(details.subtitle, style: small),
                    ],
                    if (hours.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 20,
                            color: small.color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(hours, style: small)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
