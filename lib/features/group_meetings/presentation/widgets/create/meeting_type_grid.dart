import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_type_entity.dart';
import '../../utils/group_meeting_format.dart';

/// Breakfast, lunch, high tea and dinner, two in a row.
class MeetingTypeGrid extends StatelessWidget {
  final List<GroupMeetingType> types;
  final String? selectedKey;
  final ValueChanged<GroupMeetingType> onSelected;

  const MeetingTypeGrid({
    super.key,
    required this.types,
    required this.selectedKey,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final type in types)
            SizedBox(
              width: width,
              child: _TypeCard(
                type: type,
                selected: type.key == selectedKey,
                onTap: () => onSelected(type),
              ),
            ),
        ],
      );
    },
  );
}

class _TypeCard extends StatelessWidget {
  final GroupMeetingType type;
  final bool selected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final radius = BorderRadius.circular(16);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? AppColor.primaryBlue.withValues(alpha: 0.08)
                : p.surface,
            borderRadius: radius,
            border: Border.all(
              color: selected ? AppColor.primaryBlue : p.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                GroupMeetingFormat.typeIcon(type.key),
                size: 24,
                color: selected ? AppColor.primaryBlue : p.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                type.label,
                style: AppTypography.bodyLarge.copyWith(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                GroupMeetingFormat.typeHint(type.key),
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
