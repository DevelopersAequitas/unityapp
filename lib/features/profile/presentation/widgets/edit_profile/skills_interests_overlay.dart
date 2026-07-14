import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';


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
  final List<String> _pendingSelections = [];
  bool _isManualInput = false;

  @override
  void initState() {
    super.initState();
    _updateSuggestions('');
  }

  void _updateSuggestions(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredSuggestions = widget.suggestions
            .where((s) => !widget.existingItems.contains(s) && !_pendingSelections.contains(s))
            .toList();
        _isManualInput = false;
      } else {
        _filteredSuggestions = widget.suggestions
            .where((s) =>
                s.toLowerCase().contains(query.toLowerCase()) &&
                !widget.existingItems.contains(s) &&
                !_pendingSelections.contains(s))
            .toList();
        
        // If no suggestion matches exactly, allow manual add
        _isManualInput = !_filteredSuggestions.any(
            (s) => s.toLowerCase() == query.trim().toLowerCase()) &&
            !_pendingSelections.any((s) => s.toLowerCase() == query.trim().toLowerCase()) &&
            !widget.existingItems.any((s) => s.toLowerCase() == query.trim().toLowerCase());
      }
    });
  }

  void _onSearchChanged(String query) {
    _updateSuggestions(query);
  }

  void _addToPending(String item) {
    if (item.isEmpty || _pendingSelections.contains(item) || widget.existingItems.contains(item)) return;
    setState(() {
      _pendingSelections.add(item);
      _searchController.clear();
      _updateSuggestions('');
    });
  }

  void _removeFromPending(String item) {
    setState(() {
      _pendingSelections.remove(item);
      _updateSuggestions(_searchController.text);
    });
  }

  void _confirmSelections() {
    for (final item in _pendingSelections) {
      widget.onAdd(item);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Determine height so it doesn't take the full screen but allows scrolling
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, MediaQuery.of(context).viewInsets.bottom + 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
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
          SizedBox(height: 16.0),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search or add manually...',
              prefixIcon: const Icon(Iconsax.search_normal),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
              ),
              suffixIcon: _isManualInput && _searchController.text.trim().isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.add_circle, color: AppColor.buttonbackgroundcolor),
                      onPressed: () => _addToPending(_searchController.text.trim()),
                    )
                  : null,
            ),
          ),
          
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_pendingSelections.isNotEmpty) ...[
                    SizedBox(height: 16.0),
                    Text(
                      'Selected to add',
                      style: AppTypography.body.semiBold.withColor(AppColor.buttonbackgroundcolor),
                    ),
                    SizedBox(height: 12.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: _pendingSelections.map((item) {
                        return Chip(
                          label: Text(item),
                          onDeleted: () => _removeFromPending(item),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                          labelStyle: AppTypography.caption.medium.withColor(AppColor.buttonbackgroundcolor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0),
                            side: BorderSide(color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.2)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  SizedBox(height: 16.0),
                  Text(
                    'Suggestions',
                    style: AppTypography.body.semiBold.withColor(Colors.grey.shade600),
                  ),
                  SizedBox(height: 12.0),
                  if (_filteredSuggestions.isEmpty)
                    Text('No suggestions found.', style: AppTypography.caption.withColor(Colors.grey)),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _filteredSuggestions.map((suggestion) {
                      return ActionChip(
                        label: Text(suggestion),
                        backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.05),
                        labelStyle: AppTypography.caption.medium.withColor(AppColor.buttonbackgroundcolor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.0),
                          side: BorderSide(color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1)),
                        ),
                        onPressed: () => _addToPending(suggestion),
                      );
                    }).toList(),
                  ),
                  
                  if (_isManualInput && _searchController.text.trim().isNotEmpty) ...[
                    SizedBox(height: 16.0),
                    ListTile(
                      leading: const Icon(Iconsax.add_square, color: AppColor.buttonbackgroundcolor),
                      title: Text('Add "${_searchController.text.trim()}"'),
                      onTap: () => _addToPending(_searchController.text.trim()),
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          if (_pendingSelections.isNotEmpty) ...[
            SizedBox(height: 16.0),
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
                  'Add ${_pendingSelections.length} Item${_pendingSelections.length > 1 ? 's' : ''}',
                  style: AppTypography.titleSmall.semiBold.withColor(Colors.white),
                ),
              ),
            ),
          ],
          SizedBox(height: 8.0),
        ],
      ),
    );
  }
}

