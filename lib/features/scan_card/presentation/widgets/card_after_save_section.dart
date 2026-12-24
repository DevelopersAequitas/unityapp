import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../utils/card_follow_up.dart';

/// Optional extras on the review screen: a follow-up reminder, and adding the
/// person to the phone's contacts (off unless the member turns it on).
class CardAfterSaveSection extends StatelessWidget {
  final ValueNotifier<CardFollowUp> followUp;
  final ValueNotifier<bool> toPhone;

  const CardAfterSaveSection({
    super.key,
    required this.followUp,
    required this.toPhone,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return PlannerSectionCard(
      title: 'After saving',
      icon: Icons.notifications_none_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Remind me to follow up',
            style: AppTypography.bodyLarge.copyWith(
              color: p.textPrimary,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<CardFollowUp>(
            valueListenable: followUp,
            builder: (context, selected, _) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in CardFollowUp.values)
                  ChoiceChip(
                    label: Text(
                      option.label,
                      style: AppTypography.bodyLarge.copyWith(
                        color: option == selected ? AppColor.white : p.textPrimary,
                      ),
                    ),
                    selected: option == selected,
                    selectedColor: p.accent,
                    checkmarkColor: AppColor.white,
                    backgroundColor: p.surface,
                    side: BorderSide(
                      color: option == selected ? p.accent : p.border,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => followUp.value = option,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<bool>(
            valueListenable: toPhone,
            builder: (context, on, _) => Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: on,
                onChanged: (v) => toPhone.value = v,
                title: Text(
                  'Save to my phone contacts',
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textPrimary,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
