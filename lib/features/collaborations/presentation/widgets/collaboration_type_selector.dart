import 'package:flutter/material.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_type.dart';

class CollaborationTypeSelector extends StatelessWidget {
  final List<CollaborationType> options;
  final CollaborationType? selectedType;
  final ValueChanged<CollaborationType?> onChanged;

  const CollaborationTypeSelector({
    super.key,
    required this.options,
    this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<CollaborationType>(
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Select Collaboration Type'),
      initialValue: selectedType,
      items: options
          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt.label)))
          .toList(),
      onChanged: onChanged,
      validator: (val) => val == null ? 'Please select a collaboration type' : null,
    );
  }
}
