import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../group_meeting_surfaces.dart';

/// What the host saved after the meeting.
class MeetingOutcomeSection extends StatelessWidget {
  final GroupMeetingEntity meeting;

  const MeetingOutcomeSection({super.key, required this.meeting});

  @override
  Widget build(BuildContext context) {
    final note = meeting.outcomeNote;
    final photo = meeting.outcomePhotoUrl;
    return GroupMeetingSection(
      title: 'How it went',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note != null)
            Text(
              note,
              style: AppTypography.bodyMedium.copyWith(
                color: PlannerPalette.of(context).textPrimary,
              ),
            ),
          if (photo != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: photo,
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
