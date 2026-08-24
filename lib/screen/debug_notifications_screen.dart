import 'package:flutter/material.dart';
import 'package:unity/constants/notification_catalog.dart';
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class DebugNotificationsScreen extends StatefulWidget {
  const DebugNotificationsScreen({super.key});

  @override
  State<DebugNotificationsScreen> createState() => _DebugNotificationsScreenState();
}

class _DebugNotificationsScreenState extends State<DebugNotificationsScreen> {
  String _searchQuery = '';
  NotificationCategory? _selectedCategory;

  List<NotificationCatalogItem> get _filteredItems {
    return NotificationCatalog.allItems.where((item) {
      final matchesSearch = _searchQuery.isEmpty ||
          item.id.toString().contains(_searchQuery) ||
          item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.typeKey.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (item.defaultScreen?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);

      final matchesCategory = _selectedCategory == null || item.category == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notification Catalog Tester', style: AppTypography.headingMedium),
            Text(
              '${NotificationCatalog.allItems.length} Types Cataloged • Testing Simulator',
              style: AppTypography.captionSmall.copyWith(color: AppColor.textSecondary),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(105),
          child: Column(
            children: [
              // Search input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by ID, title, type, route...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    filled: true,
                    fillColor: const Color(0xFFF1F3F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),
              ),
              // Category filter chips
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    FilterChip(
                      label: const Text('All (76)'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                      selectedColor: AppColor.primary.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: _selectedCategory == null ? FontWeight.bold : FontWeight.normal,
                        color: _selectedCategory == null ? AppColor.primary : AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ...NotificationCategory.values.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      final count = NotificationCatalog.allItems.where((i) => i.category == cat).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text('${cat.name.toUpperCase()} ($count)'),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedCategory = isSelected ? null : cat),
                          selectedColor: AppColor.primary.withValues(alpha: 0.15),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? AppColor.primary : AppColor.textSecondary,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
      body: filtered.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off_rounded, size: 48, color: AppColor.textSecondary.withValues(alpha: 0.5)),
                  const SizedBox(height: 12),
                  Text('No notifications found matching filter', style: AppTypography.bodyMedium),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
                return _buildNotificationCard(context, item);
              },
            ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationCatalogItem item) {
    final screen = item.defaultScreen ?? 'N/A (Email Only)';
    final channelName = item.channelLabel;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: item.accentColor.withValues(alpha: 0.2)),
      ),
      elevation: 0,
      color: Colors.white,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: item.accentColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(item.icon, color: item.accentColor, size: 22),
          ),
        ),
        title: Text(
          '#${item.id}: ${item.title}',
          style: AppTypography.titleSmall.bold.copyWith(fontSize: 14),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.defaultBody,
              style: AppTypography.bodySmall.copyWith(fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: item.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    channelName,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: item.accentColor),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F3F5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    screen,
                    style: const TextStyle(fontSize: 10, color: Color(0xFF495057), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Category:', item.category.name.toUpperCase()),
                _buildInfoRow('Type Key:', item.typeKey),
                _buildInfoRow('Purpose:', item.purpose),
                _buildInfoRow('Trigger Event:', item.timing),
                const SizedBox(height: 8),
                Text('Sample Payload:', style: AppTypography.captionSmall.bold),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF212529),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.samplePayload.toString(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Color(0xFF74C0FC),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      NotificationNavigationService.instance.handleNotificationData(item.samplePayload);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: item.accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text('Simulate Notification Tap (#${item.id})'),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: AppTypography.captionSmall.copyWith(color: AppColor.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: AppTypography.captionSmall.bold),
          ),
        ],
      ),
    );
  }
}
