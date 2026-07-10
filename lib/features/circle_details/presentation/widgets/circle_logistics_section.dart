import 'package:flutter/material.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleLogisticsSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleLogisticsSection({
    super.key,
    required this.circle,
  });

  @override
  Widget build(BuildContext context) {
    return CircleInfoSection(
      title: 'Meetings & Schedule',
      icon: Icons.event_repeat_rounded,
      children: [
        CircleDetailInfoRow(
          label: 'Meeting Date',
          value: circle.meetingDate.isNotEmpty ? circle.meetingDate : 'TBD',
        ),
        CircleDetailInfoRow(
          label: 'Frequency',
          value: circle.activityFrequency,
        ),
        CircleDetailInfoRow(
          label: 'Repeat Pattern',
          value: circle.meetingRepeat.isNotEmpty ? circle.meetingRepeat : 'N/A',
        ),
      ],
    );
  }
}
