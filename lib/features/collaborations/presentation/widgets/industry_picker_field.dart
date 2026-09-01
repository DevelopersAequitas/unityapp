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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Select Specific Industry',
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.grey.shade600),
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
                      final isSelected =
                          widget.selectedIndustry?.id == option.id;
                      return ListTile(
                        title: Text(
                          option.label,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check, color: AppColor.primary)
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
        Text(
          'Industry Sector *',
          style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<IndustryParent>(
          isExpanded: true,
          initialValue: _selectedParent,
          hint: Text(
            'Select industry sector',
            style: AppTypography.inputHint.withColor(Colors.grey.shade400),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
            ),
          ),
          items: widget.industries
              .map(
                (parent) => DropdownMenuItem(
                  value: parent,
                  child: Text(
                    parent.name,
                    style: AppTypography.bodyMedium.withColor(Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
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
          validator: (value) =>
              value == null ? 'Please select industry sector' : null,
        ),
        if (_selectedParent != null) ...[
          const SizedBox(height: 16),
          Text(
            'Specific Industry *',
            style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
          ),
          const SizedBox(height: 8),
          FormField<Industry?>(
            key: ValueKey<String>(widget.selectedIndustry?.id ?? ''),
            initialValue: widget.selectedIndustry,
            validator: (value) =>
                value == null ? 'Please select specific industry' : null,
            builder: (formState) {
              return InkWell(
                onTap: _showChildIndustryPicker,
                child: InputDecorator(
                  decoration: InputDecoration(
                    errorText: formState.errorText,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.primary, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 1.5),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    suffixIcon: Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  child: Text(
                    widget.selectedIndustry?.label ?? 'Tap to select specific industry',
                    style: widget.selectedIndustry != null
                        ? AppTypography.bodyMedium.withColor(Colors.black87)
                        : AppTypography.inputHint.withColor(Colors.grey.shade400),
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

