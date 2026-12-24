import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import '../sheets/edit_type_sheet.dart';

/// The type, with what to order for the host or the guest's own choice.
class MeetingTypeSection extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool canEdit;

  const MeetingTypeSection({
    super.key,
    required this.meeting,
    required this.canEdit,
  });

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    if (config.types.isEmpty) {
      AppSnackBar.showInfo(
        context,
        'The types could not be loaded. Try again.',
      );
      return;
    }
    final changes = await EditTypeSheet.show(context, meeting, config);
    if (changes != null) cubit.change(changes);
  }

  String? get _choices {
    if (meeting.isHost && meeting.choiceCounts.isNotEmpty) {
      final counts = meeting.choiceCounts.map((c) => '${c.count} ${c.label}');
      return 'To order: ${counts.join(', ')}';
    }
    final mine = meeting.myChoice;
    return mine == null ? null : 'Your choice: ${mine.label}';
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final type = meeting.type;
    final choices = _choices;
    return GroupMeetingSection(
      title: 'Type',
      actionLabel: canEdit ? (type == null ? 'Choose' : 'Change') : null,
      onAction: () => _change(context),
      child: Row(
        children: [
          Icon(
            GroupMeetingFormat.typeIcon(type?.key),
            size: 24,
            color: AppColor.primaryBlue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type?.label ?? 'Not chosen',
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (choices != null)
                  Text(
                    choices,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
