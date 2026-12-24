import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../utils/group_meeting_actions.dart';

/// The venue with its two Google Maps buttons.
class GroupMeetingPlaceView extends StatelessWidget {
  final GroupMeetingPlaceEntity place;

  const GroupMeetingPlaceView({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final address = place.address;
    final style = OutlinedButton.styleFrom(
      foregroundColor: p.textPrimary,
      side: BorderSide(color: p.border),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    );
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
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: style,
                onPressed: () => GroupMeetingActions.openMaps(
                  context,
                  GroupMeetingActions.mapUri(place),
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text(
                  'Open in Google Maps',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: style,
                onPressed: () => GroupMeetingActions.openMaps(
                  context,
                  GroupMeetingActions.directionsUri(place),
                ),
                icon: const Icon(Icons.directions_outlined, size: 18),
                label: const Text('Get directions'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
