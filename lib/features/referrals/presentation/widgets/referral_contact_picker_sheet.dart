import 'package:flutter/material.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ReferralContactPickerSheet extends StatefulWidget {
  final List<ContactPickResult> contacts;
  final ValueChanged<ContactPickResult> onSelect;

  const ReferralContactPickerSheet({
    super.key,
    required this.contacts,
    required this.onSelect,
  });

  @override
  State<ReferralContactPickerSheet> createState() => _ReferralContactPickerSheetState();
}

class _ReferralContactPickerSheetState extends State<ReferralContactPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<ContactPickResult> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.contacts;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filtered = widget.contacts;
      } else {
        _filtered = widget.contacts.where((c) {
          final name = c.displayName.toLowerCase();
          final phone = c.phone.toLowerCase();
          return name.contains(q) || phone.contains(q);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text('Select from Contacts', style: AppTypography.headingMedium.withColor(AppColor.textPrimary)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                decoration: InputDecoration(
                  hintText: 'Search contact...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: _filtered.length,
                itemBuilder: (context, index) {
                  final contact = _filtered[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                      child: Text(
                        contact.displayName.isNotEmpty ? contact.displayName[0].toUpperCase() : '?',
                        style: TextStyle(color: AppColor.buttonbackgroundcolor),
                      ),
                    ),
                    title: Text(contact.displayName, style: AppTypography.bodySmall.bold),
                    subtitle: Text(contact.phone, style: AppTypography.caption),
                    onTap: () => widget.onSelect(contact),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
