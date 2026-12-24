import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// One row to choose from: a radio button or, with [multiple], a checkbox.
class GroupMeetingOption extends StatelessWidget {
  final String label;
  final String? hint;
  final bool selected;
  final bool multiple;
  final VoidCallback onTap;

  const GroupMeetingOption({
    super.key,
    required this.label,
    this.hint,
    required this.selected,
    this.multiple = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final icon = multiple
        ? (selected ? Icons.check_box_rounded : Icons.check_box_outline_blank)
        : (selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_off_rounded);
    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? AppColor.primaryBlue.withValues(alpha: 0.07)
                  : p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColor.primaryBlue.withValues(alpha: 0.5)
                    : p.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColor.primaryBlue : p.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppTypography.bodyMedium.copyWith(
                          color: p.textPrimary,
                          fontWeight: selected
                              ? FontWeight.w500
                              : FontWeight.w400,
                        ),
                      ),
                      if (hint != null)
                        Text(
                          hint!,
                          style: AppTypography.bodySmall.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                    ],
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
