import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';

/// Time left and start time of the Home card, one under the other.
class HomeSpeedNetworkingTimes extends StatelessWidget {
  const HomeSpeedNetworkingTimes({
    super.key,
    required this.statusText,
    required this.scheduleText,
    required this.statusColor,
    required this.scheduleColor,
  });

  final String statusText;
  final String scheduleText;
  final Color statusColor;
  final Color scheduleColor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _line(
        Icons.hourglass_empty_rounded,
        statusText,
        AppTypography.labelMedium.copyWith(color: statusColor),
      ),
      const SizedBox(height: 4),
      _line(
        Icons.calendar_today_outlined,
        scheduleText,
        AppTypography.bodySmall.copyWith(color: scheduleColor),
      ),
    ],
  );

  Widget _line(IconData icon, String text, TextStyle style) => Row(
    children: [
      Icon(icon, size: 20, color: style.color),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: style)),
    ],
  );
}
