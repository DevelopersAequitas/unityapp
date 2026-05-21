import 'package:flutter/material.dart';
import 'package:unity/features/collaborations/domain/entities/industry.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class IndustryPickerField extends StatefulWidget {
  final List<IndustryParent> industries;
  final Industry? selectedIndustry;
  final ValueChanged<Industry?> onIndustrySelected;

  const IndustryPickerField({
    super.key,
    required this.industries,
    this.selectedIndustry,
    required this.onIndustrySelected,
  });

  @override
  State<IndustryPickerField> createState() => _IndustryPickerFieldState();
}

class _IndustryPickerFieldState extends State<IndustryPickerField> {
  IndustryParent? _selectedParent;

  void _showChildIndustryPicker() {
    if (_selectedParent == null || _selectedParent!.children.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Select Industry', style: AppTypography.title),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    controller: scrollController,
                    shrinkWrap: true,
                    itemCount: _selectedParent!.children.length,
                    itemBuilder: (context, index) {
                      final option = _selectedParent!.children[index];
                      final isSelected = widget.selectedIndustry?.id == option.id;
                      return ListTile(
                        title: Text(
                          option.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check, color: AppColor.primary)
                            : null,
                        onTap: () {
                          widget.onIndustrySelected(option);
                          Navigator.pop(sheetContext);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<IndustryParent>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Industry Sector'),
          initialValue: _selectedParent,
          items: widget.industries
              .map((parent) => DropdownMenuItem(
                    value: parent,
                    child: Text(parent.name, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedParent = value;
              widget.onIndustrySelected(null);
            });
            if (value != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _selectedParent == value) {
                  _showChildIndustryPicker();
                }
              });
            }
          },
          validator: (value) => value == null ? 'Please select industry sector' : null,
        ),
        if (_selectedParent != null) ...[
          const SizedBox(height: 12),
          FormField<Industry?>(
            key: ValueKey<String>(widget.selectedIndustry?.id ?? ''),
            initialValue: widget.selectedIndustry,
            validator: (value) => value == null ? 'Please select specific industry' : null,
            builder: (formState) {
              return InkWell(
                onTap: _showChildIndustryPicker,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Specific Industry',
                    errorText: formState.errorText,
                    suffixIcon: const Icon(
                      Icons.arrow_drop_down,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  child: Text(
                    widget.selectedIndustry?.label ?? 'Tap to select',
                    style: widget.selectedIndustry != null
                        ? AppTypography.bodyMedium
                        : AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
