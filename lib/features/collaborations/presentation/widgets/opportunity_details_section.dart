import 'package:flutter/material.dart';

class OpportunityDetailsSection extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController descriptionController;

  const OpportunityDetailsSection({
    super.key,
    required this.titleController,
    required this.descriptionController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: titleController,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Opportunity Title',
            hintText: 'Looking an export partner required for UAE market',
          ),
          validator: (val) {
            final text = val?.trim() ?? '';
            if (text.isEmpty) return 'Please enter an opportunity title';
            if (text.length > 80) return 'Title must be 80 characters or less';
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: descriptionController,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: 'Describe Your Opportunity',
            alignLabelWithHint: true,
            helperText: 'Explain your business, current stage, what you expect from the collaborator, and proposed model.',
          ),
          validator: (val) => (val?.trim() ?? '').isEmpty ? 'Please describe your opportunity' : null,
        ),
      ],
    );
  }
}
