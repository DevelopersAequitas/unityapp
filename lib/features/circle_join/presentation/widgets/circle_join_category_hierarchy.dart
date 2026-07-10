import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_category.dart';
import '../bloc/circle_join_bloc.dart';

class CircleJoinCategoryHierarchy extends StatelessWidget {
  final CircleJoinState state;

  const CircleJoinCategoryHierarchy({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.sectors.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColor.backgroundSecondary,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColor.borderLight),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: AppColor.textTertiary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'No specific categories found for this circle. You can still submit your request.',
                style: AppTypography.caption.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // If sectors are empty, nothing to show
    if (state.sectors.isEmpty) return const SizedBox();

    // Logic: Only show ONE dropdown at a time (the deepest relevant one)
    // If a sector is already selected (e.g. matched from circle), we don't show it
    // because it's already visible in the "Circle Details" card.

    Widget? activeDropdown;

    if (state.selectedIndustry != null &&
        state.selectedIndustry!.children.isNotEmpty) {
      // Level 3: Role
      activeDropdown = _buildDropdown(
        context: context,
        label: 'Choose Role',
        isLocked: false,
        value: state.selectedRole,
        items: state.selectedIndustry!.children,
        onChanged: (val) =>
            context.read<CircleJoinBloc>().add(SelectRoleEvent(val)),
        hintText: 'Select a role',
      );
    } else if (state.selectedSector != null &&
        state.selectedSector!.children.isNotEmpty) {
      // Level 2: Industry (Show this as 'Category' since Sector is hidden)
      activeDropdown = _buildDropdown(
        context: context,
        label: 'Choose Sub Category',
        isLocked: false,
        value: state.selectedIndustry,
        items: state.selectedSector!.children,
        onChanged: (val) =>
            context.read<CircleJoinBloc>().add(SelectIndustryEvent(val)),
        hintText: 'Select a sub category',
      );
    } else if (state.selectedSector == null) {
      // Level 1: Sector
      activeDropdown = _buildDropdown(
        context: context,
        label: 'Choose Sector',
        isLocked: false,
        value: state.selectedSector,
        items: state.sectors,
        onChanged: (val) =>
            context.read<CircleJoinBloc>().add(SelectSectorEvent(val)),
        hintText: 'Select a sector',
      );
    } else if (state.sectors.isNotEmpty && state.sectors.first.level == 4) {
      // Flat Level 4 list
      activeDropdown = _buildDropdown(
        context: context,
        label: '',
        isLocked: false,
        value: state.selectedRole,
        items: state.sectors,
        onChanged: (val) =>
            context.read<CircleJoinBloc>().add(SelectRoleEvent(val)),
        hintText: 'Select a category',
      );
    }

    if (activeDropdown == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.category_outlined,
              size: 18,
              color: AppColor.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Select Category',
              style: AppTypography.label.copyWith(color: AppColor.textPrimary),
            ),
          ],
        ),
        const SizedBox(height: 16),
        activeDropdown,
      ],
    );
  }

  Widget _buildDropdown({
    required BuildContext context,
    required String label,
    required bool isLocked,
    required CircleCategoryEntity? value,
    required List<CircleCategoryEntity> items,
    required void Function(CircleCategoryEntity?)? onChanged,
    required String hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            if (isLocked) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'FIXED',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 8,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<CircleCategoryEntity>(
          decoration: _inputDecoration(hintText),
          isExpanded: true,
          // ignore: deprecated_member_use
          value: value != null && items.any((item) => item.id == value.id)
              ? items.firstWhere((item) => item.id == value.id)
              : null,
          items: items.map((s) => _menuItem(s)).toList(),
          onChanged: isLocked ? null : onChanged,
          style: AppTypography.body.copyWith(
            color: isLocked ? AppColor.textPrimary : null,
          ),
          icon: isLocked
              ? const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: AppColor.textTertiary,
                )
              : const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColor.textSecondary,
                ),
          dropdownColor: AppColor.background,
          disabledHint: value != null
              ? Text(
                  value.name,
                  style: AppTypography.body.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : null,
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: AppTypography.inputHint,
      labelStyle: AppTypography.inputLabel.copyWith(
        color: AppColor.textSecondary,
      ),
      filled: true,
      fillColor: AppColor.backgroundLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  DropdownMenuItem<CircleCategoryEntity> _menuItem(CircleCategoryEntity c) {
    return DropdownMenuItem(
      value: c,
      child: Text(
        c.name,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodyMedium.copyWith(color: AppColor.textPrimary),
      ),
    );
  }
}
