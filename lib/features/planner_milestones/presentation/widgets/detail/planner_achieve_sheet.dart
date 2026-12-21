import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_sheet_frame.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_milestone_achieve_events.dart';
import '../../bloc/planner_milestone_detail_bloc.dart';
import '../../bloc/planner_milestone_detail_state.dart';
import 'planner_achieve_pickers.dart';

/// Step 3 of the design: close. Record the actual date, attach proof and
/// optionally keep a yearly anniversary. The target date is never changed.
class PlannerAchieveSheet extends StatelessWidget {
  const PlannerAchieveSheet({super.key});

  static Future<void> show(BuildContext context) {
    final bloc = context.read<PlannerMilestoneDetailBloc>();
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: PlannerSheetFrame.shape,
      isScrollControlled: true,
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const PlannerAchieveSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerMilestoneDetailBloc>();
    return BlocConsumer<
      PlannerMilestoneDetailBloc,
      PlannerMilestoneDetailState
    >(
      listenWhen: (a, b) => !a.milestone.isAchieved && b.milestone.isAchieved,
      listener: (context, _) => Navigator.pop(context),
      builder: (context, s) {
        return PlannerSheetFrame(
          title: 'Mark achieved',
          icon: Icons.emoji_events_outlined,
          children: [
            PlannerSectionCard(
              title: 'Proof',
              icon: Icons.event_available_outlined,
              child: Column(
                children: [
                  PlannerPickerButton(
                    icon: Icons.event_available_outlined,
                    text:
                        'Actual date: ${PlannerFormatters.date(s.achieveDate, DateTime.now())}',
                    onTap: () => PlannerAchievePickers.date(
                      context,
                      bloc,
                      s.achieveDate,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PlannerPickerButton(
                    icon: Icons.attach_file,
                    text:
                        s.evidenceName ??
                        'Attach proof, such as a signed agreement',
                    onTap: () => PlannerAchievePickers.proof(bloc),
                  ),
                ],
              ),
            ),
            PlannerSectionCard(
              title: 'Anniversary',
              icon: Icons.cake_outlined,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.achieveAnniversary,
                onChanged: (_) =>
                    bloc.add(const MilestoneAchieveAnniversaryToggled()),
                title: Text(
                  'Remember every year',
                  style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
                ),
                subtitle: Text(
                  'Schedules the next anniversary a year from the actual date.',
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
            ),
            PlannerPrimaryButton(
              label: 'Confirm achieved',
              isLoading: s.isBusy,
              onPressed: () => bloc.add(const MilestoneAchieved()),
            ),
          ],
        );
      },
    );
  }
}
