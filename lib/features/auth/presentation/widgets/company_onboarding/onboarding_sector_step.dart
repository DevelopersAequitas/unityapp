import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/pg_genie_status_banner.dart';
import '../../../../../core/widgets/pressable_scale.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../domain/entities/category_item_entity.dart';

class OnboardingSectorStep extends StatefulWidget {
  final List<CategoryItemEntity> sectors;
  final dynamic selectedSectorId;
  final dynamic suggestedSectorId;
  final ValueChanged<CategoryItemEntity> onSectorSelected;
  final VoidCallback onNext;
  final bool isLoading;
  final bool isSuggesting;

  const OnboardingSectorStep({
    super.key,
    required this.sectors,
    required this.selectedSectorId,
    this.suggestedSectorId,
    required this.onSectorSelected,
    required this.onNext,
    this.isLoading = false,
    this.isSuggesting = false,
  });

  @override
  State<OnboardingSectorStep> createState() => _OnboardingSectorStepState();
}

class _OnboardingSectorStepState extends State<OnboardingSectorStep> {
  final _searchController = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _search = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CategoryItemEntity> get _filteredList {
    final base = _search.isEmpty
        ? List<CategoryItemEntity>.from(widget.sectors)
        : widget.sectors
            .where((s) => s.name.toLowerCase().contains(_search))
            .toList();
    if (_search.isEmpty && widget.suggestedSectorId != null) {
      final idx = base.indexWhere(
        (s) => s.id.toString() == widget.suggestedSectorId.toString(),
      );
      if (idx > 0) {
        final item = base.removeAt(idx);
        base.insert(0, item);
      }
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final items = _filteredList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Choose your Sector',
          style: AppTypography.titleLarge.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Select from the 18 official Peers Global industry sectors.',
          style: AppTypography.bodySmall.copyWith(
            color: textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 12),
        if (widget.isSuggesting || widget.suggestedSectorId != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PgGenieStatusBanner(
              message: widget.isSuggesting
                  ? 'PG Genie is finding the best sector for your profile...'
                  : 'PG Genie suggests this sector as per your profile',
              isAnimating: widget.isSuggesting,
            ),
          ),
        AppTextField(
          controller: _searchController,
          hintText: 'Search sectors...',
          prefixIcon: const Icon(Icons.search, size: 20),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: widget.isLoading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? Center(
                      child: Text(
                        'No sectors found.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: textSecondary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final s = items[index];
                        final isSelected = widget.selectedSectorId != null &&
                            widget.selectedSectorId.toString() ==
                                s.id.toString();
                        final isSuggested = widget.suggestedSectorId != null &&
                            widget.suggestedSectorId.toString() ==
                                s.id.toString();

                        return PressableScale(
                          onPressed: () => widget.onSectorSelected(s),
                          pressedScale: 0.98,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColor.primaryBlue.withValues(alpha: 0.08)
                                  : (isDark
                                      ? AppColor.darkSurface
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColor.primaryBlue
                                    : (isDark
                                        ? AppColor.darkBorder
                                        : const Color(0xFFE2E8F0)),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              title: Text(
                                s.name,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isSelected
                                      ? AppColor.primaryBlue
                                      : textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSuggested)
                                    Container(
                                      margin: const EdgeInsets.only(right: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColor.primaryBlue
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'PG Genie',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColor.primaryBlue,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColor.primaryBlue,
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
        const SizedBox(height: 8),
        PrimaryPillButton(
          label: 'Next',
          onPressed: widget.selectedSectorId != null ? widget.onNext : null,
          showArrow: true,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
