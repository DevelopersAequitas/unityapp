import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_category_status_screen.dart';
import 'package:unity/features/circle_details/domain/entities/circle_category_status_entity.dart';
import '../../domain/entities/circle_category.dart';
import '../bloc/circle_join_bloc.dart';

class CircleJoinCategoryHierarchy extends StatelessWidget {
  final CircleJoinState state;
  final TextEditingController? customCategoryController;

  const CircleJoinCategoryHierarchy({
    super.key,
    required this.state,
    this.customCategoryController,
  });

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
            Icon(Icons.info_outline, size: 18, color: AppColor.textTertiary),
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
            Icon(Icons.category_outlined, size: 18, color: AppColor.primary),
            const SizedBox(width: 8),
            Text(
              'Select Category',
              style: AppTypography.label.copyWith(color: AppColor.textPrimary),
            ),
          ],
        ),
        const SizedBox(height: 16),
        activeDropdown,
        if (state.selectedRole?.name.toLowerCase() == 'other' ||
            (state.selectedRole == null &&
                state.selectedIndustry?.name.toLowerCase() == 'other') ||
            (state.selectedRole == null &&
                state.selectedIndustry == null &&
                state.selectedSector?.name.toLowerCase() == 'other')) ...[
          const SizedBox(height: 16),
          Text(
            'Specify Custom Category',
            style: AppTypography.labelSmall.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: customCategoryController,
            style: AppTypography.body,
            decoration: _inputDecoration('Enter custom category name'),
          ),
        ],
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
    // Unique list by ID
    final uniqueItems = items
        .fold<Map<int, CircleCategoryEntity>>({}, (map, item) {
          map.putIfAbsent(item.id, () => item);
          return map;
        })
        .values
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isLocked)
          Row(
            children: [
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
          ),
        if (isLocked) const SizedBox(height: 6),
        InkWell(
          onTap: isLocked || onChanged == null
              ? null
              : () async {
                  final List<OpenCategoryNodeEntity> openNodes = [];
                  final List<ClosedCategoryEntity> closedNodes = [];

                  for (final cat in uniqueItems) {
                    if (cat.isClosed) {
                      final occMap = cat.occupiedBy;
                      closedNodes.add(
                        ClosedCategoryEntity(
                          id: cat.id,
                          name: cat.name,
                          level: cat.level,
                          isClosed: true,
                          occupiedBy: occMap != null
                              ? ClosedCategoryOccupantEntity.fromJson(occMap)
                              : null,
                        ),
                      );
                    } else {
                      openNodes.add(
                        OpenCategoryNodeEntity(
                          id: cat.id,
                          name: cat.name,
                          level: cat.level,
                          children: cat.children
                              .map(
                                (child) => OpenCategoryNodeEntity(
                                  id: child.id,
                                  name: child.name,
                                  level: child.level,
                                  children: const [],
                                ),
                              )
                              .toList(),
                        ),
                      );
                    }
                  }

                  final selectedNode =
                      await Navigator.push<OpenCategoryNodeEntity>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CircleCategoryStatusScreen(
                            circleName: label.isNotEmpty
                                ? label
                                : 'Select Subcategory',
                            closedCategories: closedNodes,
                            openCategories: openNodes,
                            isSelectionMode: true,
                          ),
                        ),
                      );

                  if (selectedNode != null) {
                    try {
                      final selectedCategory = uniqueItems.firstWhere(
                        (cat) => cat.id == selectedNode.id,
                      );
                      onChanged(selectedCategory);
                    } catch (_) {
                      onChanged(
                        CircleCategoryEntity(
                          id: selectedNode.id,
                          name: selectedNode.name,
                          level: selectedNode.level,
                          children: const [],
                        ),
                      );
                    }
                  }
                },
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: _inputDecoration(hintText).copyWith(
              suffixIcon: isLocked
                  ? Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: AppColor.textTertiary,
                    )
                  : Icon(
                      Icons.keyboard_arrow_right_rounded,
                      color: AppColor.textSecondary,
                    ),
            ),
            child: Text(
              value != null ? value.name : hintText,
              style: value != null
                  ? AppTypography.body.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: isLocked
                          ? FontWeight.w600
                          : FontWeight.normal,
                    )
                  : AppTypography.inputHint,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTypography.inputHint,
      filled: true,
      fillColor: AppColor.backgroundLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}

class _CategorySearchBottomSheet extends StatefulWidget {
  final String label;
  final List<CircleCategoryEntity> items;
  final CircleCategoryEntity? selectedItem;
  final ValueChanged<CircleCategoryEntity> onSelected;

  const _CategorySearchBottomSheet({
    required this.label,
    required this.items,
    required this.selectedItem,
    required this.onSelected,
  });

  @override
  State<_CategorySearchBottomSheet> createState() =>
      __CategorySearchBottomSheetState();
}

class __CategorySearchBottomSheetState
    extends State<_CategorySearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<CircleCategoryEntity> _filteredItems;

  @override
  void initState() {
    super.initState();
    _filteredItems = List.from(widget.items);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items
            .where((item) => item.name.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final maxContentHeight = mediaQuery.size.height * 0.75;

    return Container(
      constraints: BoxConstraints(maxHeight: maxContentHeight),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.borderLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    style: AppTypography.dialogTitle.copyWith(
                      fontSize: 18,
                      color: AppColor.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: AppColor.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: AppTypography.body,
              decoration: InputDecoration(
                hintText: 'Search category...',
                hintStyle: AppTypography.inputHint,
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColor.textSecondary,
                  size: 20,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: AppColor.backgroundLight,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColor.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColor.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColor.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: _filteredItems.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text(
                      'No categories match your search',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textTertiary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _filteredItems.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, indent: 20, endIndent: 20),
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      final isSelected = widget.selectedItem?.id == item.id;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        title: Text(
                          item.name,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: AppColor.primary,
                                size: 20,
                              )
                            : null,
                        onTap: () => widget.onSelected(item),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
