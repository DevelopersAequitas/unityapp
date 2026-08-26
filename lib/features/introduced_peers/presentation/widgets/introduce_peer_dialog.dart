import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/widgets/peer_details_tile.dart';

class IntroducePeerDialog extends StatefulWidget {
  const IntroducePeerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<IntroducedPeersBloc>(),
        child: const IntroducePeerDialog(),
      ),
    );
  }

  @override
  State<IntroducePeerDialog> createState() => _IntroducePeerDialogState();
}

class _IntroducePeerDialogState extends State<IntroducePeerDialog> {
  final TextEditingController _searchController = TextEditingController();
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();

  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _searchResults = [];
  int _currentPage = 1;
  bool _isLoadingInitial = true;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  bool _isSearching = false;
  Timer? _debounceTimer;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
    _searchController.addListener(_onSearchChanged);
    _fetchPage(refresh: true);
  }

  Future<void> _loadCurrentUserId() async {
    final id = await _authStorage.getUserId();
    if (mounted && id != null) {
      setState(() {
        _currentUserId = id.toString();
      });
    }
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
        _isSearching = false;
        _searchResults = [];
      });
      if (_members.isEmpty) {
        _fetchPage(refresh: true);
      }
      return;
    }

    _filterInstantMatches(query);

    _debounceTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        _performSearch(query);
      }
    });
  }

  Map<String, dynamic> _memberModelToMap(MemberListItem m) {
    return {
      'id': m.id,
      'name': m.displayName,
      'display_name': m.displayName,
      'company_name': m.companyName,
      'city': m.city,
      'profile_photo_image': m.profilePhotoUrl,
      'profile_photo_url': m.profilePhotoUrl,
      'designation': m.designation,
      'level4_category': m.category,
      'category': m.category,
      'life_impacted_count': m.lifeImpactedCount,
      'is_verified': m.isVerified,
      'is_bookmark': m.isBookmark,
    };
  }

  void _filterInstantMatches(String query) {
    final q = query.toLowerCase();
    final allKnown = <Map<String, dynamic>>[];
    allKnown.addAll(MembersCacheService.instance.cachedMembers);
    allKnown.addAll(_members);

    final matches = <Map<String, dynamic>>[];
    final seen = <String>{};

    for (final m in allKnown) {
      final peerId = _getProp(m, 'id');
      if (_currentUserId != null && _currentUserId!.isNotEmpty && peerId == _currentUserId) continue;
      if (peerId.isNotEmpty && !seen.add(peerId)) continue;
      if (_matchesQuery(m, q)) {
        matches.add(m);
      }
    }

    setState(() {
      _isSearching = true;
      _searchResults = matches;
    });
  }

  bool _matchesQuery(Map<String, dynamic> m, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();

    final name = _getProp(m, 'name').toLowerCase();
    final firstName = (m['first_name'] ?? (m['user'] is Map ? m['user']['first_name'] : null) ?? '').toString().toLowerCase();
    final lastName = (m['last_name'] ?? (m['user'] is Map ? m['user']['last_name'] : null) ?? '').toString().toLowerCase();
    final company = _getProp(m, 'company').toLowerCase();
    final designation = _getProp(m, 'designation').toLowerCase();
    final city = _getProp(m, 'city').toLowerCase();
    final category = _getProp(m, 'category').toLowerCase();

    return name.contains(q) ||
        firstName.contains(q) ||
        lastName.contains(q) ||
        company.contains(q) ||
        designation.contains(q) ||
        city.contains(q) ||
        category.contains(q);
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;

    _filterInstantMatches(query);

    try {
      final remoteMembers = await ConnectionService().searchMembers(query);
      if (!mounted || _searchController.text.trim() != query) return;

      final combined = List<Map<String, dynamic>>.from(_searchResults);
      final seen = combined.map((m) => _getProp(m, 'id')).where((id) => id.isNotEmpty).toSet();

      for (final m in remoteMembers) {
        final map = _memberModelToMap(m);
        final peerId = _getProp(map, 'id');
        if (_currentUserId != null && _currentUserId!.isNotEmpty && peerId == _currentUserId) continue;
        if (peerId.isNotEmpty && seen.add(peerId)) {
          combined.add(map);
        }
      }

      if (mounted) {
        setState(() {
          _searchResults = combined;
        });
      }
    } catch (_) {}
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      if (map.containsKey('data')) {
        final d = map['data'];
        if (d is List) {
          return d
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else if (d is Map) {
          final dMap = Map<String, dynamic>.from(d);
          if (dMap.containsKey('items') && dMap['items'] is List) {
            return (dMap['items'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (dMap.containsKey('data') && dMap['data'] is List) {
            return (dMap['data'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (dMap.containsKey('members') && dMap['members'] is List) {
            return (dMap['members'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
      if (map.containsKey('items') && map['items'] is List) {
        return (map['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (map.containsKey('members') && map['members'] is List) {
        return (map['members'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } else if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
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
        _isLoadingInitial = true;
        _isFetchingMore = true;
        _members = [];
      });
    } else {
      setState(() {
        _isFetchingMore = true;
      });
    }

    try {
      final query = _searchController.text.trim();
      final queryParam = query.isNotEmpty ? '&search=${Uri.encodeComponent(query)}' : '';
      final endpoint =
          '/members/limited?page=$_currentPage&per_page=15$queryParam';
      final response = await _apiService.get(endpoint, requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (_searchController.text.trim() != query) {
          return;
        }
        final data = jsonDecode(response.body);
        final rawItems = _extractMembersList(data);

        bool hasMore = false;
        if (data is Map) {
          final meta = data['meta'] is Map ? data['meta'] as Map : null;
          final lastPage = meta?['last_page'] ?? meta?['lastPage'];
          final currentPageVal = meta?['current_page'] ?? meta?['currentPage'];
          if (currentPageVal != null && lastPage != null) {
            final cur = int.tryParse(currentPageVal.toString()) ?? 1;
            final last = int.tryParse(lastPage.toString()) ?? 1;
            hasMore = cur < last;
          } else {
            final links = data['links'] is Map ? data['links'] as Map : null;
            hasMore = links?['next'] != null;
          }
        } else {
          hasMore = rawItems.length >= 15;
        }

        if (mounted) {
          setState(() {
            _members.addAll(rawItems);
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
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasMore = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingInitial = false;
          _isFetchingMore = false;
        });
      }
    }
  }

  void _selectAndSubmitPeer(String peerId) {
    if (peerId.trim().isEmpty) return;
    context.read<IntroducedPeersBloc>().add(
      SubmitIntroducePeerEvent(peerId: peerId.trim()),
    );
    Navigator.of(context).pop();
  }

  String _getProp(Map<String, dynamic> m, String prop) {
    final user = (m['user'] is Map) ? m['user'] as Map<String, dynamic> : null;
    if (prop == 'id') {
      return (m['id'] ?? user?['id'] ?? m['user_id'] ?? '').toString();
    }
    if (prop == 'name') {
      return (m['name'] ??
              user?['name'] ??
              m['display_name'] ??
              user?['display_name'] ??
              m['displayName'] ??
              m['full_name'] ??
              user?['full_name'] ??
              'Peer Member')
          .toString();
    }
    if (prop == 'photo') {
      return (m['profile_photo_image'] ??
              user?['profile_photo_image'] ??
              m['profile_photo_url'] ??
              user?['profile_photo_url'] ??
              m['avatar'] ??
              user?['avatar'] ??
              '')
          .toString();
    }
    if (prop == 'company') {
      return (m['company_name'] ??
              user?['company_name'] ??
              m['company'] ??
              user?['company'] ??
              m['business_name'] ??
              user?['business_name'] ??
              '')
          .toString();
    }
    if (prop == 'designation') {
      return (m['designation'] ??
              user?['designation'] ??
              m['position'] ??
              user?['position'] ??
              m['professional_summary'] ??
              user?['professional_summary'] ??
              '')
          .toString();
    }
    if (prop == 'city') {
      final cityVal = m['city'] ?? user?['city'] ?? m['city_name'] ?? user?['city_name'];
      if (cityVal is Map) return (cityVal['name'] ?? cityVal['city_name'] ?? '').toString();
      return (cityVal ?? '').toString();
    }
    if (prop == 'impact') {
      final val =
          m['life_impacted_count'] ??
          user?['life_impacted_count'] ??
          m['total_life_impact'] ??
          user?['total_life_impact'];
      return val != null ? val.toString() : '';
    }
    if (prop == 'coins') {
      final val =
          m['coins_balance'] ??
          user?['coins_balance'] ??
          m['coins'] ??
          user?['coins'];
      return val != null ? val.toString() : '';
    }
    if (prop == 'category') {
      final l4 = m['level4_category'] ??
          user?['level4_category'] ??
          m['level_4_category'] ??
          user?['level_4_category'];
      if (l4 != null && l4.toString().trim().isNotEmpty && l4.toString().trim() != 'null') {
        return l4.toString().trim();
      }
      final cats = m['categories'] ?? user?['categories'];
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
      return (m['category'] ?? user?['category'] ?? '').toString();
    }
    return '';
  }

  List<Map<String, dynamic>> get _displayList {
    if (_searchController.text.trim().isNotEmpty) {
      return _searchResults;
    }

    return _members.where((m) {
      if (_currentUserId == null || _currentUserId!.isEmpty) return true;
      final peerId = _getProp(m, 'id');
      final userMap =
          (m['user'] is Map) ? m['user'] as Map<String, dynamic> : null;
      final userId = (userMap?['id'] ?? m['user_id'])?.toString();

      return peerId != _currentUserId && userId != _currentUserId;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final displayList = _displayList;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12.0),
          Center(
            child: Container(
              width: 40.0,
              height: 4.0,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
          ),
          const SizedBox(height: 16.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Introduce a Peer',
                      style: AppTypography.headingMedium.copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Text(
                  'Select a member from the network to introduce.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
                const SizedBox(height: 12.0),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => _onSearchChanged(),
                  decoration: InputDecoration(
                    hintText: 'Search by Name, Company, City...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              _fetchPage(refresh: true);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColor.backgroundLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12.0),
          Expanded(
            child: _isLoadingInitial
                ? const Center(child: CircularProgressIndicator())
                : displayList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.person_search_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No members found',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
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
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 8.0,
                      ),
                      itemCount: displayList.length +
                          (!_isSearching && (_hasMore || _isFetchingMore) ? 1 : 0),
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index >= displayList.length) {
                          if (!_isSearching && _hasMore && !_isFetchingMore) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _fetchPage();
                            });
                          }
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final member = displayList[index];
                        final peerId = _getProp(member, 'id');

                        return PeerDetailsTile(
                          member: member,
                          action: ElevatedButton(
                            onPressed: () => _selectAndSubmitPeer(peerId),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Introduce',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          onTap: () => _selectAndSubmitPeer(peerId),
                        );
                      },
                    ),
                  ),
          ),
          // Padding(
          //   padding: const EdgeInsets.all(12.0),
          //   child: TextButton.icon(
          //     onPressed: () => _showManualIdDialog(context),
          //     icon: const Icon(Icons.edit_note_rounded, size: 20),
          //     label: const Text('Enter Peer ID Manually'),
          //   ),
          // ),
        ],
      ),
    );
  }
}
