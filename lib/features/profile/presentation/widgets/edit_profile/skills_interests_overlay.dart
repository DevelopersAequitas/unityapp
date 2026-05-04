import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';

class SkillsInterestsOverlay extends StatefulWidget {
  final String title;
  final List<String> suggestions;
  final List<String> existingItems;
  final Function(String) onAdd;

  const SkillsInterestsOverlay({
    super.key,
    required this.title,
    required this.suggestions,
    required this.existingItems,
    required this.onAdd,
  });

  @override
  State<SkillsInterestsOverlay> createState() => _SkillsInterestsOverlayState();
}

class _SkillsInterestsOverlayState extends State<SkillsInterestsOverlay> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _filteredSuggestions = [];
  bool _isManualInput = false;

  @override
  void initState() {
    super.initState();
    _filteredSuggestions = widget.suggestions
        .where((s) => !widget.existingItems.contains(s))
        .toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredSuggestions = widget.suggestions
            .where((s) => !widget.existingItems.contains(s))
            .toList();
        _isManualInput = false;
      } else {
        _filteredSuggestions = widget.suggestions
            .where((s) =>
                s.toLowerCase().contains(query.toLowerCase()) &&
                !widget.existingItems.contains(s))
            .toList();
        
        // If no suggestion matches exactly, allow manual add
        _isManualInput = !_filteredSuggestions.any(
            (s) => s.toLowerCase() == query.trim().toLowerCase());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, MediaQuery.of(context).viewInsets.bottom + 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(2.5.h)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: AppTypography.title.bold.withColor(AppColor.textHeading),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search or add manually...',
              prefixIcon: const Icon(Iconsax.search_normal),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(1.5.h),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(1.5.h),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(1.5.h),
                borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
              ),
              suffixIcon: _isManualInput && _searchController.text.trim().isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.add_circle, color: AppColor.buttonbackgroundcolor),
                      onPressed: () {
                        widget.onAdd(_searchController.text.trim());
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            'Suggestions',
            style: AppTypography.body.semiBold.withColor(Colors.grey.shade600),
          ),
          SizedBox(height: 1.5.h),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 2.w,
                runSpacing: 1.h,
                children: _filteredSuggestions.map((suggestion) {
                  return ActionChip(
                    label: Text(suggestion),
                    backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.05),
                    labelStyle: AppTypography.caption.medium.withColor(AppColor.buttonbackgroundcolor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(2.h),
                      side: BorderSide(color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1)),
                    ),
                    onPressed: () {
                      widget.onAdd(suggestion);
                      _onSearchChanged(_searchController.text);
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          if (_isManualInput && _searchController.text.trim().isNotEmpty) ...[
            SizedBox(height: 2.h),
            ListTile(
              leading: const Icon(Iconsax.add_square, color: AppColor.buttonbackgroundcolor),
              title: Text('Add "${_searchController.text.trim()}"'),
              onTap: () {
                widget.onAdd(_searchController.text.trim());
                _searchController.clear();
                _onSearchChanged('');
              },
            ),
          ],
          SizedBox(height: 1.h),
        ],
      ),
    );
  }
}
