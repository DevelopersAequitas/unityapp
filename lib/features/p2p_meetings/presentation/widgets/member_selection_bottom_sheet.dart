import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';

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
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _loadedMembers = [];
  List<Map<String, dynamic>> _allPlatformMembers = [];
  List<Map<String, dynamic>> _searchResults = [];

  int _currentPage = 1;
  bool _isFetchingPage = false;
  bool _hasMore = true;
  bool _isSearching = false;
  bool _isLoadingAllForSearch = false;

  Timer? _debounceTimer;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    AuthStorage().getUserId().then((id) {
      if (mounted && id != null) {
        setState(() {
          _currentUserId = id;
        });
      }
    });

    _searchController.text = widget.initialQuery;
    _searchController.addListener(_onSearchChanged);

    // 1. Load initial page for default scroll list
    _fetchPage(refresh: true);

    // 2. Pre-fetch all platform members directly from API in background for live instant search
    _loadAllPlatformMembersDirectly();

    if (widget.initialQuery.trim().isNotEmpty) {
      _performSearch(widget.initialQuery.trim());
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
      return;
    }

    _filterMatches(query);

    // If all platform members are not yet loaded, perform debounced full fetch & search
    if (_allPlatformMembers.isEmpty) {
      _debounceTimer = Timer(const Duration(milliseconds: 200), () {
        if (mounted) {
          _performSearch(query);
        }
      });
    }
  }

  Future<void> _loadAllPlatformMembersDirectly() async {
    if (_isLoadingAllForSearch || _allPlatformMembers.isNotEmpty) return;
    _isLoadingAllForSearch = true;

    try {
      final page1Response = await _apiService.get(
        '${ApiEndpoints.membersLimited}?page=1&per_page=100',
        requiresAuth: true,
      );

      if (page1Response.statusCode != 200 && page1Response.statusCode != 201) {
        _isLoadingAllForSearch = false;
        return;
      }

      final page1Data = jsonDecode(page1Response.body);
      final rawList = <Map<String, dynamic>>[];
      rawList.addAll(_extractMembersList(page1Data));

      int lastPage = 1;
      if (page1Data is Map) {
        final meta = page1Data['meta'] is Map ? page1Data['meta'] as Map : null;
        final lp = meta?['last_page'] ?? meta?['lastPage'];
        if (lp != null) {
          lastPage = int.tryParse(lp.toString()) ?? 1;
        }
      }

      if (lastPage > 1) {
        final pageFutures = <Future>[];
        for (int p = 2; p <= lastPage; p++) {
          pageFutures.add(
            _apiService.get(
              '${ApiEndpoints.membersLimited}?page=$p&per_page=100',
              requiresAuth: true,
            ),
          );
        }

        final responses = await Future.wait(pageFutures);
        for (final r in responses) {
          if (r.statusCode == 200 || r.statusCode == 201) {
            final d = jsonDecode(r.body);
            rawList.addAll(_extractMembersList(d));
          }
        }
      }

      final uniqueMap = <String, Map<String, dynamic>>{};
      for (final m in rawList) {
        final id = _getMemberId(m);
        if (id.isNotEmpty) {
          uniqueMap[id] = m;
        }
      }

      if (mounted) {
        setState(() {
          _allPlatformMembers = uniqueMap.values.toList();
        });

        final query = _searchController.text.trim();
        if (query.isNotEmpty) {
          _filterMatches(query);
        }
      }
    } catch (_) {
    } finally {
      _isLoadingAllForSearch = false;
    }
  }

  void _filterMatches(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    final pool = <Map<String, dynamic>>[];
    pool.addAll(_allPlatformMembers);
    pool.addAll(widget.members);
    pool.addAll(_loadedMembers);

    final matches = <Map<String, dynamic>>[];
    final seen = <String>{};

    for (final m in pool) {
      if (_isCurrentUser(m)) continue;
      final id = _getMemberId(m);
      if (id.isNotEmpty && !seen.add(id)) continue;
      if (_matchesQuery(m, q)) {
        matches.add(m);
      }
    }

    setState(() {
      _isSearching = true;
      _searchResults = matches;
    });
  }

  Future<void> _performSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    _filterMatches(q);

    if (_allPlatformMembers.isEmpty) {
      await _loadAllPlatformMembersDirectly();
      if (mounted) {
        _filterMatches(_searchController.text.trim());
      }
    }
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
    if (_isFetchingPage && !refresh) return;
    if (!refresh && !_hasMore) return;

    if (refresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _loadedMembers = [];
      });
    }

    setState(() {
      _isFetchingPage = true;
    });

    try {
      final response = await _apiService.get(
        '${ApiEndpoints.membersLimited}?page=$_currentPage&per_page=15',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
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
          _isFetchingPage = false;
        });
      }
    }
  }

  bool _isCurrentUser(Map<String, dynamic> m) {
    if (_currentUserId == null || _currentUserId!.isEmpty) return false;
    final userMap = m['user'] is Map ? m['user'] as Map<String, dynamic> : null;
    final peerMap = m['peer'] is Map ? m['peer'] as Map<String, dynamic> : null;
    final connectedUserMap =
        m['connected_user'] is Map ? m['connected_user'] as Map<String, dynamic> : null;

    if (userMap != null || peerMap != null || connectedUserMap != null) {
      final targetPeerId = (userMap?['id'] ??
              peerMap?['id'] ??
              connectedUserMap?['id'] ??
              m['connected_user_id'] ??
              m['peer_id'])
          ?.toString();
      if (targetPeerId != null && targetPeerId.isNotEmpty) {
        return targetPeerId == _currentUserId;
      }
    }

    final id = m['id']?.toString();
    final memberId = m['member_id']?.toString();
    return id == _currentUserId || memberId == _currentUserId;
  }

  String _getMemberId(Map<String, dynamic> m) {
    final userMap = m['user'] is Map ? m['user'] as Map<String, dynamic> : null;
    final peerMap = m['peer'] is Map ? m['peer'] as Map<String, dynamic> : null;
    final connectedUserMap =
        m['connected_user'] is Map ? m['connected_user'] as Map<String, dynamic> : null;

    if (userMap != null && userMap['id'] != null) {
      return userMap['id'].toString();
    }
    if (peerMap != null && peerMap['id'] != null) {
      return peerMap['id'].toString();
    }
    if (connectedUserMap != null && connectedUserMap['id'] != null) {
      return connectedUserMap['id'].toString();
    }
    if (m['connected_user_id'] != null &&
        m['connected_user_id'].toString().isNotEmpty) {
      return m['connected_user_id'].toString();
    }
    if (m['peer_id'] != null && m['peer_id'].toString().isNotEmpty) {
      return m['peer_id'].toString();
    }
    if (m['id'] != null && m['id'].toString().isNotEmpty) {
      return m['id'].toString();
    }
    if (m['member_id'] != null && m['member_id'].toString().isNotEmpty) {
      return m['member_id'].toString();
    }
    return '';
  }

  bool _matchesQuery(Map<String, dynamic> m, String query) {
    if (query.isEmpty) return false;
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return false;

    final user = (m['user'] is Map) ? m['user'] as Map<String, dynamic> : null;
    final name = (m['name'] ??
            user?['name'] ??
            m['display_name'] ??
            user?['display_name'] ??
            m['displayName'] ??
            m['full_name'] ??
            user?['full_name'] ??
            '')
        .toString()
        .toLowerCase();
    final firstName =
        (m['first_name'] ?? user?['first_name'] ?? '').toString().toLowerCase();
    final lastName =
        (m['last_name'] ?? user?['last_name'] ?? '').toString().toLowerCase();
    final fullName = '$firstName $lastName'.trim();
    final company = (m['company_name'] ??
            user?['company_name'] ??
            m['company'] ??
            user?['company'] ??
            m['business_name'] ??
            user?['business_name'] ??
            '')
        .toString()
        .toLowerCase();
    final cityVal =
        m['city'] ?? user?['city'] ?? m['city_name'] ?? user?['city_name'];
    final city = (cityVal is Map
            ? (cityVal['name'] ?? cityVal['city_name'] ?? '')
            : cityVal ?? '')
        .toString()
        .toLowerCase();
    final designation = (m['designation'] ??
            user?['designation'] ??
            m['position'] ??
            user?['position'] ??
            m['professional_summary'] ??
            user?['professional_summary'] ??
            '')
        .toString()
        .toLowerCase();
    final category = (m['level4_category'] ??
            user?['level4_category'] ??
            m['level_4_category'] ??
            user?['level_4_category'] ??
            m['category'] ??
            user?['category'] ??
            '')
        .toString()
        .toLowerCase();

    return name.contains(q) ||
        firstName.contains(q) ||
        lastName.contains(q) ||
        fullName.contains(q) ||
        company.contains(q) ||
        city.contains(q) ||
        designation.contains(q) ||
        category.contains(q);
  }

  List<Map<String, dynamic>> get _displayList {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      return _searchResults;
    }

    final combined = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    for (final m in _loadedMembers) {
      if (_isCurrentUser(m)) continue;
      final id = _getMemberId(m);
      if (id.isEmpty || !seenIds.contains(id)) {
        if (id.isNotEmpty) seenIds.add(id);
        combined.add(m);
      }
    }

    return combined;
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList;
    final showLoadingIndicator = _isFetchingPage && _loadedMembers.isEmpty;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Select a Peer',
            style: AppTypography.bodyMedium.copyWith(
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
                ? Center(
                    child: CircularProgressIndicator(color: AppColor.primary),
                  )
                : list.isEmpty
                    ? Center(
                        child: Text(
                          'No members found',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (ScrollNotification scrollInfo) {
                          if (!_isSearching &&
                              scrollInfo.metrics.pixels >=
                                  scrollInfo.metrics.maxScrollExtent - 200) {
                            _fetchPage();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          itemCount: list.length +
                              (!_isSearching && (_hasMore || _isFetchingPage)
                                  ? 1
                                  : 0),
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            thickness: 0.5,
                            color: AppColor.border.withValues(alpha: 0.5),
                          ),
                          itemBuilder: (context, index) {
                            if (index >= list.length) {
                              if (!_isSearching &&
                                  _hasMore &&
                                  !_isFetchingPage) {
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  _fetchPage();
                                });
                              }
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColor.primary,
                                  ),
                                ),
                              );
                            }
                            final member = list[index];

                            return PeerDetailsTile(
                              member: member,
                              onTap: () {
                                widget.onSelect(member);
                                Navigator.pop(context);
                              },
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
