import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../utils/group_meeting_actions.dart';

/// The venue, and directions to it.
class GroupMeetingPlaceView extends StatelessWidget {
  final GroupMeetingPlaceEntity place;

  const GroupMeetingPlaceView({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final address = place.address;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          place.name,
          style: AppTypography.bodyLarge.copyWith(
            color: p.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (address != null && address != place.name)
          Text(
            address,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColor.primaryBlue,
            side: const BorderSide(color: AppColor.primaryBlue),
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => GroupMeetingActions.openDirections(context, place),
          icon: const Icon(Icons.directions_outlined, size: 20),
          label: const Text('Get directions'),
        ),
      ],
    );
  }
}
