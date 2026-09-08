import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Time picker chip used in Quiet Hours settings.
class SettingsQuietHoursTimeChip extends StatelessWidget {
  final String label;
  final String timeString;
  final ValueChanged<String> onTimeSelected;

  const SettingsQuietHoursTimeChip({
    super.key,
    required this.label,
    required this.timeString,
    required this.onTimeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final parsedTime = _parseTime(timeString);
    final displayFormatted = _formatTimeDisplay(parsedTime);

    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: parsedTime,
        );
        if (picked != null) {
          onTimeSelected(_formatToApi(picked));
        }
      },
      borderRadius: BorderRadius.circular(10.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: AppColor.backgroundSecondary,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(
            color: AppColor.dividerLight.withValues(alpha: 0.8),
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.textSecondary,
                fontSize: 11.0,
              ),
            ),
            const SizedBox(height: 4.0),
            Row(
              children: [
                Icon(
                  Iconsax.clock,
                  size: 16.0,
                  color: AppColor.primary,
                ),
                const SizedBox(width: 6.0),
                Text(
                  displayFormatted,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColor.headingtext,
                    fontSize: 14.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static TimeOfDay _parseTime(String timeString) {
    try {
      final parts = timeString.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return const TimeOfDay(hour: 22, minute: 0);
    }
  }

  static String _formatTimeDisplay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  static String _formatToApi(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
