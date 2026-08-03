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
    final meetingDate = circle.meetingDate.isNotEmpty ? circle.meetingDate : 'TBD';
    final frequency = circle.activityFrequency.isNotEmpty ? circle.activityFrequency : 'Weekly';
    final repeat = circle.meetingRepeat.isNotEmpty ? circle.meetingRepeat : 'N/A';

    return CircleInfoSection(
      title: 'Meetings & Schedule',
      icon: Icons.event_repeat_rounded,
      children: [
        CircleDetailInfoPair(
          label1: 'Meeting Date',
          value1: meetingDate,
          label2: 'Frequency',
          value2: frequency,
        ),
        if (circle.meetingRepeat.isNotEmpty)
          CircleDetailInfoRow(
            label: 'Repeat Pattern',
            value: repeat,
          ),
      ],
    );
  }
}
