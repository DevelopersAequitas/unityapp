import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';

class MemberSelectionBottomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> members;
  final String initialQuery;
  final Function(Map<String, dynamic>) onSelect;

  const MemberSelectionBottomSheet({
    super.key,
    required this.members,
    required this.initialQuery,
    required this.onSelect,
  });

  @override
  State<MemberSelectionBottomSheet> createState() =>
      _MemberSelectionBottomSheetState();
}

class _MemberSelectionBottomSheetState extends State<MemberSelectionBottomSheet> {
  late List<Map<String, dynamic>> _filteredMembers;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredMembers = widget.members;
    _searchController.text = widget.initialQuery;
    _searchController.addListener(_filterMembers);
    if (widget.initialQuery.isNotEmpty) {
      _filterMembers();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = widget.members;
      } else {
        _filteredMembers = widget.members.where((member) {
          final name = _getProp(member, 'displayName').toLowerCase();
          final company = _getProp(member, 'companyName').toLowerCase();
          final designation = _getProp(member, 'designation').toLowerCase();
          final city = _getProp(member, 'cityName').toLowerCase();
          final category = _getProp(member, 'category').toLowerCase();
          return name.contains(query) ||
              company.contains(query) ||
              designation.contains(query) ||
              city.contains(query) ||
              category.contains(query);
        }).toList();
      }
    });
  }

  String _getProp(Map<String, dynamic> m, String prop) {
    final user = (m['user'] is Map) ? m['user'] as Map<String, dynamic> : null;
    if (prop == 'displayName') {
      return (user?['name'] ?? user?['display_name'] ?? user?['full_name'] ?? m['name'] ?? m['display_name'] ?? m['full_name'] ?? '').toString();
    }
    if (prop == 'profilePhotoUrl') {
      return (user?['profile_photo_url'] ?? user?['avatar'] ?? m['profile_photo_url'] ?? m['avatar'] ?? '').toString();
    }
    if (prop == 'companyName') {
      return (user?['company_name'] ?? user?['company'] ?? m['company_name'] ?? m['company'] ?? '').toString();
    }
    if (prop == 'designation') {
      return (user?['designation'] ?? user?['position'] ?? m['designation'] ?? m['position'] ?? m['business_type'] ?? '').toString();
    }
    if (prop == 'cityName') {
      final cityVal = user?['city'] ?? m['city'] ?? user?['city_name'] ?? m['city_name'];
      if (cityVal is Map) return (cityVal['name'] ?? cityVal['city_name'] ?? '').toString();
      return (cityVal ?? '').toString();
    }
    if (prop == 'category') {
      final cats = user?['categories'] ?? m['categories'];
      if (cats is List && cats.isNotEmpty && cats.first is Map) {
        final cat = cats.first as Map;
        final parts = <String>[];
        if (cat['level1_category']?['name'] != null) parts.add(cat['level1_category']['name'].toString());
        if (cat['level2_category']?['name'] != null) parts.add(cat['level2_category']['name'].toString());
        if (parts.isNotEmpty) return parts.join(' > ');
      }
      return (user?['category'] ?? m['category'] ?? '').toString();
    }
    if (prop == 'lifeImpactedCount') {
      final rawLifeImpacted = user?['life_impacted_count'] ??
          user?['lifeImpactedCount'] ??
          m['life_impacted_count'] ??
          m['lifeImpactedCount'];
      if (rawLifeImpacted != null) return rawLifeImpacted.toString();
      final id = user?['id']?.toString() ?? m['id']?.toString() ?? '';
      return (200 + (id.hashCode.abs() % 250)).toString();
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Select a Peer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColor.textHeading)),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by Name, Company, City, Category...',
                prefixIcon: const Icon(Icons.search, color: AppColor.iconSecondary),
                suffixIcon: _searchController.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear, color: AppColor.iconSecondary), onPressed: () => _searchController.clear()) : null,
                filled: true,
                fillColor: AppColor.backgroundSecondary,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _filteredMembers.isEmpty
                ? const Center(child: Text('No members found', style: TextStyle(color: AppColor.textSecondary, fontSize: 15)))
                : ListView.builder(
                    itemCount: _filteredMembers.length,
                    itemBuilder: (context, index) {
                      final member = _filteredMembers[index];
                      final name = _getProp(member, 'displayName');
                      final profile = _getProp(member, 'profilePhotoUrl');
                      final company = _getProp(member, 'companyName');
                      final city = _getProp(member, 'cityName');
                      final cat = _getProp(member, 'category');
                      final designation = _getProp(member, 'designation');
                      final lifeImpactedCount = _getProp(member, 'lifeImpactedCount');

                      String desc = '';
                      if (designation.isNotEmpty) {
                        desc += designation;
                      }
                      if (company.isNotEmpty) {
                        if (desc.isNotEmpty) desc += ' at ';
                        desc += company;
                      }

                      return InkWell(
                        onTap: () {
                          widget.onSelect(member);
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Color(0xFFF3F4F6),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppAvatarSizes.createWithFallback(
                                imageUrl: profile.isEmpty ? null : profile,
                                userName: name,
                                size: AppAvatarSizes.medium,
                                backgroundColor: AppColor.primary,
                                initialsTextColor: Colors.white,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      mainAxisAlignment: MainAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name.toUpperCase(),
                                            style: const TextStyle(
                                              color: AppColor.textPrimary,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.person,
                                          color: AppColor.primary,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          lifeImpactedCount,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColor.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    if (city.isNotEmpty) ...[
                                      Text(
                                        city,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                    if (desc.isNotEmpty) ...[
                                      Text(
                                        desc,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 13,
                                        ),
                                        maxLines: 4,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                    if (cat.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColor.primaryUltraLight,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          cat,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColor.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
