import 'package:flutter/material.dart';
import 'collaborations_constants.dart';

class ScopeGeographySection extends StatelessWidget {
  final String? selectedScope;
  final String? selectedPreferredModel;
  final TextEditingController countriesController;
  final ValueChanged<String?> onScopeChanged;
  final ValueChanged<String?> onModelChanged;

  const ScopeGeographySection({
    super.key,
    this.selectedScope,
    this.selectedPreferredModel,
    required this.countriesController,
    required this.onScopeChanged,
    required this.onModelChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Scope'),
          initialValue: selectedScope,
          items: scopeOptions
              .map((opt) => DropdownMenuItem(value: opt.value, child: Text(opt.label)))
              .toList(),
          onChanged: onScopeChanged,
          validator: (val) => (val == null || val.isEmpty) ? 'Please select collaboration scope' : null,
        ),
        if (selectedScope == 'international') ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: countriesController,
            decoration: const InputDecoration(
              labelText: 'Countries of Interest',
              hintText: 'E.g., AE, SA, OM',
              helperText: 'Enter country codes (e.g., IN, AE, UK).',
            ),
            validator: (val) {
              if (selectedScope == 'international' && (val == null || val.trim().isEmpty)) {
                return 'Please specify Countries of Interest.';
              }
              return null;
            },
          ),
        ],
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Preferred Model (Optional)'),
          initialValue: selectedPreferredModel,
          items: preferredModelOptions
              .map((opt) => DropdownMenuItem(value: opt.value, child: Text(opt.label)))
              .toList(),
          onChanged: onModelChanged,
        ),
      ],
    );
  }
}
