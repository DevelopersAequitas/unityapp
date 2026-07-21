import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class SkillsInterestsOverlay extends StatefulWidget {
  final String title;
  final List<String> suggestions;
  final List<String> existingItems;
  final Function(String)? onAdd;
  final Function(int)? onRemove;
  final Function(List<String>)? onSave;

  const SkillsInterestsOverlay({
    super.key,
    required this.title,
    required this.suggestions,
    required this.existingItems,
    this.onAdd,
    this.onRemove,
    this.onSave,
  });

  @override
  State<SkillsInterestsOverlay> createState() => _SkillsInterestsOverlayState();
}

class _SkillsInterestsOverlayState extends State<SkillsInterestsOverlay> {
  final TextEditingController _searchController = TextEditingController();
  late List<String> _currentSelections;
  List<String> _filteredSuggestions = [];
  bool _isManualInput = false;

  @override
  void initState() {
    super.initState();
    _currentSelections = List.from(widget.existingItems);
    _updateSuggestions('');
  }

  void _updateSuggestions(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredSuggestions = List.from(widget.suggestions);
        _isManualInput = false;
      } else {
        _filteredSuggestions = widget.suggestions
            .where((s) => s.toLowerCase().contains(q))
            .toList();

        _isManualInput = !_currentSelections.any((s) => s.toLowerCase() == q) &&
            !widget.suggestions.any((s) => s.toLowerCase() == q);
      }
    });
  }

  void _toggleSelection(String item) {
    if (item.isEmpty) return;
    setState(() {
      if (_currentSelections.contains(item)) {
        _currentSelections.remove(item);
      } else {
        _currentSelections.add(item);
      }
      _updateSuggestions(_searchController.text);
    });
  }

  void _addManualItem(String item) {
    final trimmed = item.trim();
    if (trimmed.isEmpty || _currentSelections.contains(trimmed)) return;
    setState(() {
      _currentSelections.add(trimmed);
      _searchController.clear();
      _updateSuggestions('');
    });
  }

  void _confirmSelections() {
    if (widget.onSave != null) {
      widget.onSave!(_currentSelections);
    } else {
      // Find removed items and sort indices in descending order to prevent index shift
      final removedIndices = <int>[];
      for (int i = 0; i < widget.existingItems.length; i++) {
        if (!_currentSelections.contains(widget.existingItems[i])) {
          removedIndices.add(i);
        }
      }
      removedIndices.sort((a, b) => b.compareTo(a));

      for (final idx in removedIndices) {
        if (widget.onRemove != null) {
          widget.onRemove!(idx);
        }
      }

      final added = _currentSelections
          .where((e) => !widget.existingItems.contains(e))
          .toList();

      for (final a in added) {
        if (widget.onAdd != null) {
          widget.onAdd!(a);
        }
      }
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(
        16.0,
        16.0,
        16.0,
        MediaQuery.of(context).viewInsets.bottom + 16.0,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle indicator
          Center(
            child: Container(
              width: 36.0,
              height: 4.0,
              margin: const EdgeInsets.only(bottom: 12.0),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
          ),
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
          const SizedBox(height: 12.0),
          TextField(
            controller: _searchController,
            onChanged: _updateSuggestions,
            autofocus: false,
            decoration: InputDecoration(
              hintText: 'Search or add manually...',
              prefixIcon: const Icon(Iconsax.search_normal),
              filled: true,
              fillColor: AppColor.backgroundLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide.none,
              ),
              suffixIcon: _isManualInput && _searchController.text.trim().isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.add_circle, color: AppColor.buttonbackgroundcolor),
                      onPressed: () => _addManualItem(_searchController.text.trim()),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 16.0),

          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Section: Selected Items
                  Row(
                    children: [
                      Text(
                        'Selected',
                        style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
                      ),
                      const SizedBox(width: 8.0),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
                        decoration: BoxDecoration(
                          color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Text(
                          '${_currentSelections.length}',
                          style: AppTypography.caption.bold.withColor(AppColor.buttonbackgroundcolor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  if (_currentSelections.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Text(
                        'No items selected yet. Tap suggestions below to select.',
                        style: AppTypography.caption.withColor(Colors.grey.shade500),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: _currentSelections.map((item) {
                          return InputChip(
                            label: Text(item),
                            selected: true,
                            showCheckmark: true,
                            checkmarkColor: Colors.white,
                            onDeleted: () => _toggleSelection(item),
                            onPressed: () => _toggleSelection(item),
                            deleteIcon: const Icon(Icons.cancel_rounded, size: 16, color: Colors.white),
                            backgroundColor: AppColor.buttonbackgroundcolor,
                            selectedColor: AppColor.buttonbackgroundcolor,
                            labelStyle: AppTypography.caption.medium.withColor(Colors.white),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.0),
                              side: BorderSide.none,
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  const Divider(),
                  const SizedBox(height: 8.0),

                  // Suggestions / Available Section
                  Text(
                    'Suggestions',
                    style: AppTypography.body.semiBold.withColor(Colors.grey.shade600),
                  ),
                  const SizedBox(height: 10.0),
                  if (_filteredSuggestions.isEmpty && !_isManualInput)
                    Text('No suggestions found.', style: AppTypography.caption.withColor(Colors.grey)),

                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _filteredSuggestions.map((suggestion) {
                      final isSelected = _currentSelections.contains(suggestion);
                      return FilterChip(
                        label: Text(suggestion),
                        selected: isSelected,
                        showCheckmark: isSelected,
                        checkmarkColor: Colors.white,
                        selectedColor: AppColor.buttonbackgroundcolor,
                        backgroundColor: Colors.grey.shade100,
                        labelStyle: AppTypography.caption.medium.withColor(
                          isSelected ? Colors.white : AppColor.textHeading,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.0),
                          side: BorderSide(
                            color: isSelected
                                ? AppColor.buttonbackgroundcolor
                                : Colors.grey.shade300,
                          ),
                        ),
                        onSelected: (_) => _toggleSelection(suggestion),
                      );
                    }).toList(),
                  ),

                  if (_isManualInput && _searchController.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 14.0),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        side: BorderSide(color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3)),
                      ),
                      tileColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.05),
                      leading: Icon(Icons.add_circle_outline, color: AppColor.buttonbackgroundcolor),
                      title: Text(
                        'Add "${_searchController.text.trim()}"',
                        style: AppTypography.body.semiBold.withColor(AppColor.buttonbackgroundcolor),
                      ),
                      onTap: () => _addManualItem(_searchController.text.trim()),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16.0),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _confirmSelections,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
              child: Text(
                'Save Selections (${_currentSelections.length})',
                style: AppTypography.titleSmall.semiBold.withColor(Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 8.0),
        ],
      ),
    );
  }
}
