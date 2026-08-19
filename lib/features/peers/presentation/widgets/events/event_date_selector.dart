import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class EventDateSelector extends StatelessWidget {
  final String selectedDateRange;
  final DateTime? customSelectedDate;
  final ValueChanged<String> onDateRangeSelected;
  final ValueChanged<DateTime?> onCustomDateSelected;

  const EventDateSelector({
    super.key,
    required this.selectedDateRange,
    required this.customSelectedDate,
    required this.onDateRangeSelected,
    required this.onCustomDateSelected,
  });

  String get _displayTitle {
    if (customSelectedDate != null) {
      return DateFormat('dd MMM yyyy').format(customSelectedDate!);
    }
    if (selectedDateRange != 'All') {
      return selectedDateRange;
    }
    return DateFormat('dd MMM yyyy').format(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PopupMenuButton<String>(
            color: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) async {
              if (value == 'Custom') {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: customSelectedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: ColorScheme.light(
                          primary: AppColor.primary,
                          onPrimary: Colors.white,
                          onSurface: AppColor.textPrimary,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  onCustomDateSelected(picked);
                  onDateRangeSelected('Custom');
                }
              } else {
                onCustomDateSelected(null);
                onDateRangeSelected(value);
              }
            },
            itemBuilder: (context) => [
              _buildMenuItem('All', 'All'),
              _buildMenuItem('Today', 'Today'),
              _buildMenuItem('This Month', 'This Month'),
              _buildMenuItem('Custom', 'Pick a Date...'),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColor.backgroundSecondary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (selectedDateRange != 'All' || customSelectedDate != null)
                      ? AppColor.primary
                      : AppColor.borderLight,
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _displayTitle,
                    style: AppTypography.titleSmall.bold.copyWith(
                      color: AppColor.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColor.primary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (selectedDateRange != 'All' || customSelectedDate != null)
            GestureDetector(
              onTap: () {
                onCustomDateSelected(null);
                onDateRangeSelected('All');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColor.primaryUltraLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      'Clear Date',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.close_rounded, size: 14, color: AppColor.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(String value, String label) {
    final isSelected = selectedDateRange == value && customSelectedDate == null;
    return PopupMenuItem<String>(
      value: value,
      child: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? AppColor.primary : AppColor.textPrimary,
        ),
      ),
    );
  }
}
