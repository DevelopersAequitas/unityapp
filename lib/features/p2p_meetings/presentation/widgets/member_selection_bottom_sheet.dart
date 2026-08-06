import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/members_cache_service.dart';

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

class _MemberSelectionBottomSheetState
    extends State<MemberSelectionBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _loadedMembers = [];
  int _currentPage = 1;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  Timer? _debounceTimer;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = MembersCacheService.instance.currentUserId;
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      MembersCacheService.instance.getCurrentUserId().then((id) {
        if (mounted && id != null) {
          setState(() {
            _currentUserId = id;
          });
        }
      });
    }

    _searchController.text = widget.initialQuery;
    _searchController.addListener(_onSearchChanged);
    _fetchPage(refresh: true);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _loadedMembers = [];
        _currentPage = 1;
        _hasMore = true;
      });
      _fetchPage(refresh: true);
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _fetchPage(refresh: true);
    });
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return List<Map<String, dynamic>>.from(dataMap['items']);
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return List<Map<String, dynamic>>.from(data['items']);
      } else if (data.containsKey('data') && data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
    } else if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }

  Future<void> _fetchPage({bool refresh = false}) async {
    if (_isFetchingMore && !refresh) return;
    if (!refresh && !_hasMore) return;

    if (refresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _loadedMembers = [];
      });
    }

    setState(() {
      _isFetchingMore = true;
    });

    try {
      final query = _searchController.text.trim();
      final apiService = ApiService();
      final response = await apiService.get(
        '/members/limited?page=$_currentPage&per_page=20&search=${Uri.encodeComponent(query)}',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (_searchController.text.trim() != query) {
          return;
        }
        final data = jsonDecode(response.body);
        final rawItems = _extractMembersList(data);

        bool hasMore = true;
        if (data is Map<String, dynamic>) {
          final meta = data['meta'] is Map ? data['meta'] as Map<String, dynamic> : null;
          final lastPage = meta?['last_page'] ?? meta?['lastPage'];
          final currentPageVal = meta?['current_page'] ?? meta?['currentPage'];
          if (currentPageVal != null && lastPage != null) {
            final cur = int.tryParse(currentPageVal.toString()) ?? 1;
            final last = int.tryParse(lastPage.toString()) ?? 1;
            hasMore = cur < last;
          } else {
            final links = data['links'] is Map ? data['links'] as Map<String, dynamic> : null;
            hasMore = links?['next'] != null;
          }
        } else {
          hasMore = rawItems.isNotEmpty;
        }

        if (mounted) {
          setState(() {
            _loadedMembers.addAll(rawItems);
            _currentPage++;
            _hasMore = hasMore;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasMore = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasMore = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingMore = false;
        });
      }
    }
  }

  bool _isCurrentUser(Map<String, dynamic> m) {
    if (_currentUserId == null || _currentUserId!.isEmpty) return false;
    final id = m['id']?.toString();
    final userId = m['user_id']?.toString();
    final userMap = m['user'] is Map ? m['user'] as Map<String, dynamic> : null;
    final nestedId = userMap?['id']?.toString();
    final nestedUserId = userMap?['user_id']?.toString();

    return id == _currentUserId ||
        userId == _currentUserId ||
        nestedId == _currentUserId ||
        nestedUserId == _currentUserId;
  }

  String _getMemberId(Map<String, dynamic> m) {
    final id = m['id']?.toString();
    if (id != null && id.isNotEmpty) return id;
    final userId = m['user_id']?.toString();
    if (userId != null && userId.isNotEmpty) return userId;
    if (m['user'] is Map) {
      final nestedId = m['user']['id']?.toString();
      if (nestedId != null && nestedId.isNotEmpty) return nestedId;
    }
    return '';
  }

  bool _matchesQuery(Map<String, dynamic> m, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();

    final name = _getProp(m, 'displayName').toLowerCase();
    final company = _getProp(m, 'companyName').toLowerCase();
    final city = _getProp(m, 'cityName').toLowerCase();
    final cat = _getProp(m, 'category').toLowerCase();
    final designation = _getProp(m, 'designation').toLowerCase();

    return name.contains(q) ||
        company.contains(q) ||
        city.contains(q) ||
        cat.contains(q) ||
        designation.contains(q);
  }

  List<Map<String, dynamic>> get _displayList {
    final query = _searchController.text.trim();
    final rawBaseList = widget.members.isNotEmpty
        ? widget.members
        : <Map<String, dynamic>>[];

    final localMatches = rawBaseList.where((m) {
      if (_isCurrentUser(m)) return false;
      return _matchesQuery(m, query);
    }).toList();

    final combined = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    for (final m in localMatches) {
      if (_isCurrentUser(m)) continue;
      final id = _getMemberId(m);
      if (id.isNotEmpty) seenIds.add(id);
      combined.add(m);
    }

    for (final m in _loadedMembers) {
      if (_isCurrentUser(m)) continue;
      if (query.isNotEmpty && !_matchesQuery(m, query)) continue;
      final id = _getMemberId(m);
      if (id.isEmpty || !seenIds.contains(id)) {
        if (id.isNotEmpty) seenIds.add(id);
        combined.add(m);
      }
    }

    return combined;
  }

  String _getProp(Map<String, dynamic> m, String prop) {
    final user = (m['user'] is Map) ? m['user'] as Map<String, dynamic> : null;
    if (prop == 'displayName') {
      return (user?['name'] ??
              user?['display_name'] ??
              user?['full_name'] ??
              m['name'] ??
              m['display_name'] ??
              m['displayName'] ??
              m['full_name'] ??
              '')
          .toString();
    }
    if (prop == 'profilePhotoUrl') {
      return (user?['profile_photo_url'] ??
              user?['avatar'] ??
              m['profile_photo_url'] ??
              m['profilePhotoUrl'] ??
              m['avatar'] ??
              '')
          .toString();
    }
    if (prop == 'companyName') {
      return (user?['company_name'] ??
              user?['company'] ??
              m['company_name'] ??
              m['companyName'] ??
              m['company'] ??
              '')
          .toString();
    }
    if (prop == 'designation') {
      return (user?['designation'] ??
              user?['position'] ??
              m['designation'] ??
              m['position'] ??
              m['business_type'] ??
              '')
          .toString();
    }
    if (prop == 'cityName') {
      final cityVal =
          user?['city'] ?? m['city'] ?? user?['city_name'] ?? m['city_name'];
      if (cityVal is Map) {
        return (cityVal['name'] ?? cityVal['city_name'] ?? '').toString();
      }
      return (cityVal ?? '').toString();
    }
    if (prop == 'category') {
      final l4 = user?['level4_category'] ?? m['level4_category'];
      if (l4 != null && l4.toString().trim().isNotEmpty) {
        return l4.toString().trim();
      }
      final cats = user?['categories'] ?? m['categories'];
      if (cats is List && cats.isNotEmpty && cats.first is Map) {
        final cat = cats.first as Map;
        final parts = <String>[];
        if (cat['level1_category']?['name'] != null) {
          parts.add(cat['level1_category']['name'].toString());
        }
        if (cat['level2_category']?['name'] != null) {
          parts.add(cat['level2_category']['name'].toString());
        }
        if (parts.isNotEmpty) return parts.join(' > ');
      }
      return (user?['category'] ?? m['category'] ?? '').toString();
    }
    if (prop == 'lifeImpactedCount') {
      final rawLifeImpacted =
          user?['life_impacted_count'] ??
          user?['lifeImpactedCount'] ??
          m['life_impacted_count'] ??
          m['lifeImpactedCount'];
      if (rawLifeImpacted != null) return rawLifeImpacted.toString();
      final id = user?['id']?.toString() ?? m['id']?.toString() ?? '';
      return (200 + (id.hashCode.abs() % 250)).toString();
    }
    if (prop == 'isVerified') {
      final verified = user?['is_verified'] == true ||
          user?['is_verified_peer'] == true ||
          m['is_verified'] == true ||
          m['is_verified_peer'] == true ||
          user?['isVerified'] == true ||
          m['isVerified'] == true;
      return verified ? 'true' : 'false';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList;
    final showLoadingIndicator =
        widget.members.isEmpty && _isFetchingMore && _loadedMembers.isEmpty;
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Select a Peer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by Name, Company, City, Category...',
                prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: AppColor.iconSecondary),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: AppColor.backgroundSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: showLoadingIndicator
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? Center(
                    child: Text(
                      'No members found',
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification scrollInfo) {
                      if (scrollInfo.metrics.pixels >=
                          scrollInfo.metrics.maxScrollExtent - 200) {
                        _fetchPage();
                      }
                      return false;
                    },
                    child: ListView.builder(
                      itemCount: list.length + (_isFetchingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= list.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final member = list[index];
                        final name = _getProp(member, 'displayName');
                        final profile = _getProp(member, 'profilePhotoUrl');
                        final company = _getProp(member, 'companyName');
                        final city = _getProp(member, 'cityName');
                        final cat = _getProp(member, 'category');
                        final designation = _getProp(member, 'designation');
                        final lifeImpactedCount = _getProp(
                          member,
                          'lifeImpactedCount',
                        );
                        final isVerified = _getProp(member, 'isVerified') == 'true';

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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              name.toUpperCase(),
                                              style: TextStyle(
                                                color: AppColor.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isVerified) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEFF6FF),
                                                borderRadius: BorderRadius.circular(100),
                                                border: Border.all(
                                                  color: const Color(0xFFBFDBFE),
                                                  width: 1,
                                                ),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.verified,
                                                    size: 10,
                                                    color: Color(0xFF2563EB),
                                                  ),
                                                  SizedBox(width: 3),
                                                  Text(
                                                    'VERIFIED',
                                                    style: TextStyle(
                                                      fontSize: 8.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: Color(0xFF2563EB),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.person,
                                            color: AppColor.primary,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            lifeImpactedCount,
                                            style: TextStyle(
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
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColor.primaryUltraLight,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            cat,
                                            style: TextStyle(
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
          ),
        ],
      ),
    );
  }
}
