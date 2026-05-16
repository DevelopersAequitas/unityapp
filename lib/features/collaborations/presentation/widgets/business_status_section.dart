import 'package:flutter/material.dart';
import 'collaborations_constants.dart';

class BusinessStatusSection extends StatelessWidget {
  final String? selectedBusinessStage;
  final String? selectedYearsInOperation;
  final String? selectedUrgency;
  final ValueChanged<String?> onStageChanged;
  final ValueChanged<String?> onYearsChanged;
  final ValueChanged<String?> onUrgencyChanged;

  const BusinessStatusSection({
    super.key,
    this.selectedBusinessStage,
    this.selectedYearsInOperation,
    this.selectedUrgency,
    required this.onStageChanged,
    required this.onYearsChanged,
    required this.onUrgencyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Business Stage'),
          initialValue: selectedBusinessStage,
          items: businessStageOptions
              .map((opt) => DropdownMenuItem(value: opt.value, child: Text(opt.label)))
              .toList(),
          onChanged: onStageChanged,
          validator: (val) => (val == null || val.isEmpty) ? 'Please select business stage' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Years in Operation'),
          initialValue: selectedYearsInOperation,
          items: yearsInOperationOptions
              .map((opt) => DropdownMenuItem(value: opt.value, child: Text(opt.label)))
              .toList(),
          onChanged: onYearsChanged,
          validator: (val) => (val == null || val.isEmpty) ? 'Please select years in operation' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Urgency'),
          initialValue: selectedUrgency,
          items: urgencyOptions
              .map((opt) => DropdownMenuItem(value: opt.value, child: Text(opt.label)))
              .toList(),
          onChanged: onUrgencyChanged,
          validator: (val) => (val == null || val.isEmpty) ? 'Please select urgency' : null,
        ),
      ],
    );
  }
}
