import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';

class EventDropdownFilters extends StatelessWidget {
  final String selectedFormat;
  final String selectedOpenTo;
  final String selectedDateRange;
  final String selectedTopic;
  final ValueChanged<String> onFormatChanged;
  final ValueChanged<String> onOpenToChanged;
  final ValueChanged<String> onDateRangeChanged;
  final ValueChanged<String> onTopicChanged;

  const EventDropdownFilters({
    super.key,
    required this.selectedFormat,
    required this.selectedOpenTo,
    required this.selectedDateRange,
    required this.selectedTopic,
    required this.onFormatChanged,
    required this.onOpenToChanged,
    required this.onDateRangeChanged,
    required this.onTopicChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _buildDropdownChip(
            label: 'Format',
            selectedValue: selectedFormat,
            items: const ['All', 'Virtual', 'In-Person'],
            onChanged: onFormatChanged,
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Open To',
            selectedValue: selectedOpenTo,
            items: const ['All', 'Members Only', 'Guests welcome'],
            onChanged: onOpenToChanged,
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Date Range',
            selectedValue: selectedDateRange,
            items: const ['All', 'Today', 'This Weekend', 'This Month'],
            onChanged: onDateRangeChanged,
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Topic',
            selectedValue: selectedTopic,
            items: const ['All', 'Tech', 'Gala', 'AI', 'Product'],
            onChanged: onTopicChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownChip({
    required String label,
    required String selectedValue,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    final displayLabel = selectedValue == 'All' ? label : selectedValue;
    final isCustom = selectedValue != 'All';

    return PopupMenuButton<String>(
      onSelected: onChanged,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) {
        return items.map((item) {
          return PopupMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: TextStyle(
                fontWeight: item == selectedValue
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: item == selectedValue
                    ? AppColor.primary
                    : AppColor.textPrimary,
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCustom ? AppColor.primary : AppColor.borderLight,
            width: isCustom ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isCustom
                    ? AppColor.primary
                    : AppColor.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: isCustom
                  ? AppColor.primary
                  : AppColor.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
