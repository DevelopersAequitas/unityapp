import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/platform_back_button.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import '../../domain/entities/circle_category_status_entity.dart';
import '../../data/datasources/circle_details_remote_data_source.dart';
import '../../data/repositories_impl/circle_details_repository_impl.dart';

class CircleCategoryStatusScreen extends StatefulWidget {
  final String circleName;
  final String? circleId;
  final List<ClosedCategoryEntity> closedCategories;
  final List<OpenCategoryNodeEntity> openCategories;
  final bool isSelectionMode;
  final ValueChanged<OpenCategoryNodeEntity>? onCategorySelected;

  const CircleCategoryStatusScreen({
    super.key,
    required this.circleName,
    this.circleId,
    this.closedCategories = const [],
    required this.openCategories,
    this.isSelectionMode = false,
    this.onCategorySelected,
  });

  @override
  State<CircleCategoryStatusScreen> createState() =>
      _CircleCategoryStatusScreenState();
}

class _FlattenedOpenCategory {
  final OpenCategoryNodeEntity node;
  final String? breadcrumbs;

  const _FlattenedOpenCategory({
    required this.node,
    this.breadcrumbs,
  });
}

class _CircleCategoryStatusScreenState
    extends State<CircleCategoryStatusScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<OpenCategoryNodeEntity> _openCategories = const [];
  List<ClosedCategoryEntity> _closedCategories = const [];
  TabController? _tabController;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _openCategories = List.from(widget.openCategories);
    _closedCategories = List.from(widget.closedCategories);

    if (!widget.isSelectionMode) {
      _tabController = TabController(length: 2, vsync: this);
      _tabController!.addListener(() {
        if (mounted) setState(() {});
      });
    }

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });

    if (widget.circleId != null && widget.circleId!.isNotEmpty) {
      _refreshCategoriesSilently();
    }
  }

  @override
  void didUpdateWidget(covariant CircleCategoryStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openCategories != oldWidget.openCategories && _openCategories.isEmpty) {
      _openCategories = List.from(widget.openCategories);
    }
    if (widget.closedCategories != oldWidget.closedCategories && _closedCategories.isEmpty) {
      _closedCategories = List.from(widget.closedCategories);
    }
  }

  Future<void> _refreshCategoriesSilently() async {
    if (widget.circleId == null || widget.circleId!.isEmpty) return;
    if (_isRefreshing) return;
    _isRefreshing = true;

    try {
      final repo = CircleDetailsRepositoryImpl(
        CircleDetailsRemoteDataSourceImpl(ApiService()),
      );
      final results = await Future.wait([
        repo.getOpenCategories(widget.circleId!),
        repo.getClosedCategories(widget.circleId!),
      ]);

      if (mounted) {
        setState(() {
          _openCategories = results[0] as List<OpenCategoryNodeEntity>;
          _closedCategories = results[1] as List<ClosedCategoryEntity>;
        });
      }
    } catch (e) {
      debugPrint('Error silently refreshing categories: $e');
    } finally {
      _isRefreshing = false;
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<_FlattenedOpenCategory> _collectOpenItems(
    List<OpenCategoryNodeEntity> nodes, [
    String? parentPath,
  ]) {
    final List<_FlattenedOpenCategory> result = [];
    for (final node in nodes) {
      final currentPath = parentPath != null && parentPath.isNotEmpty
          ? '$parentPath > ${node.name}'
          : node.name;

      if (node.children.isEmpty || node.level == 4) {
        if (!node.isClosed) {
          result.add(
            _FlattenedOpenCategory(
              node: node,
              breadcrumbs: parentPath,
            ),
          );
        }
      }

      if (node.children.isNotEmpty) {
        result.addAll(_collectOpenItems(node.children, currentPath));
      }
    }
    return result;
  }

  int _getOpenLeafCount(List<OpenCategoryNodeEntity> nodes) {
    int count = 0;
    for (final node in nodes) {
      if (node.children.isEmpty) {
        if (!node.isClosed) count++;
      } else {
        count += _getOpenLeafCount(node.children);
      }
    }
    return count;
  }

  List<_FlattenedOpenCategory> _getFilteredOpenCategories() {
    final allOpen = _collectOpenItems(_openCategories);
    if (_searchQuery.isEmpty) return allOpen;
    return allOpen.where((item) {
      final nameMatches = item.node.name.toLowerCase().contains(_searchQuery);
      final breadcrumbMatches =
          item.breadcrumbs?.toLowerCase().contains(_searchQuery) ?? false;
      return nameMatches || breadcrumbMatches;
    }).toList();
  }

  List<ClosedCategoryEntity> _getFilteredClosedCategories() {
    if (_searchQuery.isEmpty) return _closedCategories;
    return _closedCategories.where((item) {
      final nameMatches = item.name.toLowerCase().contains(_searchQuery);
      final p2Matches =
          item.parentLevel2?.name.toLowerCase().contains(_searchQuery) ?? false;
      final p3Matches =
          item.parentLevel3?.name.toLowerCase().contains(_searchQuery) ?? false;
      final occupantMatches = item.occupants.any((occ) =>
          occ.userName.toLowerCase().contains(_searchQuery) ||
          occ.companyName.toLowerCase().contains(_searchQuery) ||
          (occ.designation?.toLowerCase().contains(_searchQuery) ?? false) ||
          (occ.city?.toLowerCase().contains(_searchQuery) ?? false));
      return nameMatches || p2Matches || p3Matches || occupantMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isSelectionMode && _tabController == null) {
      _tabController = TabController(length: 2, vsync: this);
      _tabController!.addListener(() {
        if (mounted) setState(() {});
      });
    }

    final openCount = _getOpenLeafCount(_openCategories);
    final closedCount = _closedCategories.length;

    final double bottomHeight = widget.isSelectionMode ? 64 : 112;

    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        backgroundColor: AppColor.backgroundSecondary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: const PlatformBackButton(),
        centerTitle: true,
        title: Text(
          widget.isSelectionMode
              ? 'Select Category'
              : 'Categories (${widget.circleName})',
          style: AppTypography.title.copyWith(
            color: AppColor.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(bottomHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _searchController,
                  style: AppTypography.body.copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: widget.isSelectionMode
                        ? 'Search categories...'
                        : (_tabController?.index == 1
                            ? 'Search closed categories or members...'
                            : 'Search open categories...'),
                    hintStyle: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColor.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColor.cardBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColor.cardBorder.withValues(alpha: 0.5),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColor.cardBorder.withValues(alpha: 0.5),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.primary),
                    ),
                  ),
                ),
              ),
              if (!widget.isSelectionMode && _tabController != null)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: AppColor.cardBorder.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppColor.primary,
                    indicatorWeight: 3,
                    labelColor: AppColor.primary,
                    unselectedLabelColor: AppColor.textSecondary,
                    labelStyle: AppTypography.label.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    unselectedLabelStyle: AppTypography.label.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Open'),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$openCount',
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Closed'),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$closedCount',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      body: widget.isSelectionMode
          ? _buildOpenCategoriesView()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOpenCategoriesView(),
                _buildClosedCategoriesView(),
              ],
            ),
    );
  }

  Widget _buildOpenCategoriesView() {
    final filtered = _getFilteredOpenCategories();

    Widget content;
    if (filtered.isEmpty) {
      content = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 48,
                    color: AppColor.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _searchQuery.isEmpty
                        ? 'No open categories available.'
                        : 'No open categories match "$_searchQuery"',
                    style: AppTypography.body.copyWith(
                      color: AppColor.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      content = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = filtered[index];
          final node = item.node;

          return InkWell(
            onTap: () {
              if (widget.isSelectionMode) {
                if (widget.onCategorySelected != null) {
                  widget.onCategorySelected!(node);
                }
                Navigator.of(context).pop(node);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RecommendPeerFormScreen(
                      initialCategory: node.name,
                      initialCategoryId: node.id,
                      initialCircleId: widget.circleId,
                      initialCircleName: widget.circleName,
                    ),
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColor.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColor.cardBorder.withValues(alpha: 0.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.lock_open_rounded,
                      size: 18,
                      color: Colors.green.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          node.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.textPrimary,
                            fontSize: 14,
                            height: 1.25,
                          ),
                        ),
                        if (item.breadcrumbs != null &&
                            item.breadcrumbs!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            item.breadcrumbs!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        if (!widget.isSelectionMode) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 12,
                                color: AppColor.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tap to recommend a peer',
                                style: AppTypography.caption.copyWith(
                                  color: AppColor.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (widget.isSelectionMode)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Select',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Open',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshCategoriesSilently,
      child: content,
    );
  }

  Widget _buildClosedCategoriesView() {
    final filtered = _getFilteredClosedCategories();

    Widget content;
    if (filtered.isEmpty) {
      content = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 48,
                    color: AppColor.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _searchQuery.isEmpty
                        ? 'No closed categories in this circle.'
                        : 'No closed categories match "$_searchQuery"',
                    style: AppTypography.body.copyWith(
                      color: AppColor.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      content = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final category = filtered[index];
          final String parentBreadcrumbs = [
            if (category.parentLevel2?.name != null &&
                category.parentLevel2!.name.isNotEmpty)
              category.parentLevel2!.name,
            if (category.parentLevel3?.name != null &&
                category.parentLevel3!.name.isNotEmpty)
              category.parentLevel3!.name,
          ].join(' > ');

          return Container(
            decoration: BoxDecoration(
              color: AppColor.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColor.cardBorder.withValues(alpha: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.lock_rounded,
                          size: 18,
                          color: Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: AppTypography.body.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            if (parentBreadcrumbs.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                parentBreadcrumbs,
                                style: AppTypography.caption.copyWith(
                                  color: AppColor.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Closed',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (category.occupants.isNotEmpty) ...[
                  Divider(
                    height: 1,
                    color: AppColor.cardBorder.withValues(alpha: 0.4),
                  ),
                  ...category.occupants.map((occupant) => _buildOccupantTile(occupant)),
                ] else ...[
                  Divider(
                    height: 1,
                    color: AppColor.cardBorder.withValues(alpha: 0.4),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: AppColor.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Occupied by a circle member',
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshCategoriesSilently,
      child: content,
    );
  }

  Widget _buildOccupantTile(ClosedCategoryOccupantEntity occupant) {
    final String subtitleText = [
      if (occupant.designation != null && occupant.designation!.isNotEmpty)
        occupant.designation!,
      if (occupant.companyName.isNotEmpty) occupant.companyName,
    ].join(' • ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (occupant.userId.isEmpty) return;

          String? currentUserId;
          try {
            final profileState = context.read<ProfileBloc>().state;
            if (profileState is ProfileSuccess) {
              currentUserId = profileState.profile.id;
            }
          } catch (_) {}

          if (currentUserId != null && occupant.userId == currentUserId) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(isOwnProfile: true),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    MemberProfileScreen(memberId: occupant.userId),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UserStatusAvatar(
                userId: occupant.userId,
                avatarUrl: occupant.profilePhotoUrl ?? '',
                userName: occupant.userName,
                size: 38,
                showRank: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      occupant.userName.isNotEmpty
                          ? occupant.userName
                          : 'Circle Member',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    if (subtitleText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColor.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    if (occupant.city != null &&
                        occupant.city!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 11,
                            color: AppColor.textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              occupant.city!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: AppColor.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (occupant.userId.isNotEmpty)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColor.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
