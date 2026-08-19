import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/shared_widgets/platform_back_button.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/services/api_service.dart';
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
    required this.closedCategories,
    required this.openCategories,
    this.isSelectionMode = false,
    this.onCategorySelected,
  });

  @override
  State<CircleCategoryStatusScreen> createState() =>
      _CircleCategoryStatusScreenState();
}

class _CircleCategoryStatusScreenState extends State<CircleCategoryStatusScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late List<ClosedCategoryEntity> _closedCategories;
  late List<OpenCategoryNodeEntity> _openCategories;

  @override
  void initState() {
    super.initState();
    _closedCategories = List.from(widget.closedCategories);
    _openCategories = List.from(widget.openCategories);
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });

    if (widget.circleId != null && widget.circleId!.isNotEmpty) {
      _refreshCategoriesSilently();
    }
  }

  Future<void> _refreshCategoriesSilently() async {
    if (widget.circleId == null || widget.circleId!.isEmpty) return;
    try {
      final repo = CircleDetailsRepositoryImpl(
        CircleDetailsRemoteDataSourceImpl(ApiService()),
      );
      final closed = await repo.getClosedCategories(widget.circleId!);
      final open = await repo.getOpenCategories(widget.circleId!);
      if (mounted) {
        setState(() {
          _closedCategories = closed;
          _openCategories = open;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  int _getOpenLevel4Count(List<OpenCategoryNodeEntity> nodes) {
    int count = 0;
    for (final node in nodes) {
      if (node.level == 4 || node.children.isEmpty) {
        count++;
      }
      if (node.children.isNotEmpty) {
        count += _getOpenLevel4Count(node.children);
      }
    }
    return count;
  }

  List<OpenCategoryNodeEntity> _collectLevel4Nodes(
    List<OpenCategoryNodeEntity> nodes,
  ) {
    final List<OpenCategoryNodeEntity> result = [];
    for (final node in nodes) {
      if (node.level == 4 || node.children.isEmpty) {
        result.add(node);
      }
      if (node.children.isNotEmpty) {
        result.addAll(_collectLevel4Nodes(node.children));
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final openLevel4Count = _getOpenLevel4Count(_openCategories);

    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        backgroundColor: AppColor.backgroundSecondary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: const PlatformBackButton(),
        centerTitle: true,
        title: Text(
          'Categories (${widget.circleName})',
          style: AppTypography.title.copyWith(
            color: AppColor.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: TextField(
                  controller: _searchController,
                  style: AppTypography.body.copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search categories...',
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
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                height: 40,
                decoration: BoxDecoration(
                  color: AppColor.cardBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColor.cardBorder.withValues(alpha: 0.5),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColor.textSecondary,
                  labelStyle: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  unselectedLabelStyle: AppTypography.label.copyWith(
                    fontWeight: FontWeight.normal,
                    fontSize: 13,
                  ),
                  tabs: [
                    Tab(text: 'Closed (${_closedCategories.length})'),
                    Tab(text: 'Open ($openLevel4Count)'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildClosedCategoriesView(), _buildOpenCategoriesView()],
      ),
    );
  }

  Widget _buildClosedCategoriesView() {
    final filtered = _closedCategories.where((cat) {
      if (_searchQuery.isEmpty) return true;
      final nameMatch = cat.name.toLowerCase().contains(_searchQuery);
      final occupantMatch = cat.occupants.any((occ) =>
          occ.userName.toLowerCase().contains(_searchQuery) ||
          occ.companyName.toLowerCase().contains(_searchQuery) ||
          (occ.businessSubCategory?.toLowerCase().contains(_searchQuery) ?? false));
      final fallbackMatch =
          cat.occupiedBy?.userName.toLowerCase().contains(_searchQuery) == true ||
          cat.occupiedBy?.companyName.toLowerCase().contains(_searchQuery) == true;
      return nameMatch || occupantMatch || fallbackMatch;
    }).toList();

    Widget content;
    if (filtered.isEmpty) {
      content = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: Center(
              child: Text(
                _searchQuery.isEmpty
                    ? 'No closed categories.'
                    : 'No closed categories match "$_searchQuery"',
                style: AppTypography.body.copyWith(
                  color: AppColor.textSecondary,
                ),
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
          final cat = filtered[index];
          final occupants = cat.occupants.isNotEmpty
              ? cat.occupants
              : (cat.occupiedBy != null
                  ? [cat.occupiedBy!]
                  : <ClosedCategoryOccupantEntity>[]);

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColor.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        cat.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColor.textPrimary,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
                if (occupants.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...occupants.map((occ) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _OccupantMemberTile(
                        userId: occ.userId,
                        fallbackName: occ.userName,
                        fallbackCompany: occ.companyName,
                        fallbackAvatar: occ.profilePhotoUrl,
                        fallbackDesignation: occ.designation,
                        fallbackCity: occ.city,
                        fallbackCountry: occ.country,
                        fallbackCategory: occ.businessSubCategory,
                      ),
                    );
                  }),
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

  Widget _buildOpenCategoriesView() {
    final allLevel4Nodes = _collectLevel4Nodes(_openCategories);
    final filtered = allLevel4Nodes.where((node) {
      if (_searchQuery.isEmpty) return true;
      return node.name.toLowerCase().contains(_searchQuery);
    }).toList();

    Widget content;
    if (filtered.isEmpty) {
      content = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: Center(
              child: Text(
                _searchQuery.isEmpty
                    ? 'No open categories available.'
                    : 'No open categories match "$_searchQuery"',
                style: AppTypography.body.copyWith(
                  color: AppColor.textSecondary,
                ),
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
          final node = filtered[index];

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
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColor.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColor.cardBorder.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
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
                        if (!widget.isSelectionMode) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Tap to recommend a peer',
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
                  if (widget.isSelectionMode)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Select',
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
}

class _OccupantMemberTile extends StatefulWidget {
  final String userId;
  final String fallbackName;
  final String fallbackCompany;
  final String? fallbackAvatar;
  final String? fallbackDesignation;
  final String? fallbackCity;
  final String? fallbackCountry;
  final String? fallbackCategory;

  const _OccupantMemberTile({
    required this.userId,
    required this.fallbackName,
    required this.fallbackCompany,
    this.fallbackAvatar,
    this.fallbackDesignation,
    this.fallbackCity,
    this.fallbackCountry,
    this.fallbackCategory,
  });

  @override
  State<_OccupantMemberTile> createState() => _OccupantMemberTileState();
}

class _OccupantMemberTileState extends State<_OccupantMemberTile> {
  MemberDetail? _memberDetail;

  @override
  void initState() {
    super.initState();
    if (widget.userId.isNotEmpty) {
      final cached = ConnectionService.getCachedMemberDetail(widget.userId);
      if (cached != null) {
        _memberDetail = cached;
      }
      _fetchMemberDetails(skipIfCached: cached != null);
    }
  }

  Future<void> _fetchMemberDetails({bool skipIfCached = false}) async {
    try {
      final service = ConnectionService();
      final detail = await service.getMemberDetail(
        widget.userId,
        forceRefresh: !skipIfCached,
      );
      if (mounted) {
        setState(() {
          _memberDetail = detail;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final detail = _memberDetail;

    final String name =
        (detail?.displayName != null && detail!.displayName.trim().isNotEmpty)
        ? detail.displayName.trim()
        : (widget.fallbackName.trim().isNotEmpty
              ? widget.fallbackName.trim()
              : 'Peer Member');

    final String avatar =
        (detail?.profilePhotoUrl != null &&
            detail!.profilePhotoUrl!.trim().isNotEmpty)
        ? detail.profilePhotoUrl!.trim()
        : (widget.fallbackAvatar?.trim() ?? '');

    final String? company =
        (detail?.companyName != null && detail!.companyName!.trim().isNotEmpty)
        ? detail.companyName!.trim()
        : (widget.fallbackCompany.trim().isNotEmpty
              ? widget.fallbackCompany.trim()
              : null);

    final String? designation =
        (detail?.designation != null && detail!.designation!.trim().isNotEmpty)
        ? detail.designation!.trim()
        : (widget.fallbackDesignation?.trim().isNotEmpty == true
              ? widget.fallbackDesignation!.trim()
              : null);

    final String? city =
        (detail?.city?.name != null && detail!.city!.name.trim().isNotEmpty)
        ? detail.city!.name.trim()
        : ((detail?.businessCity != null &&
                  detail!.businessCity!.trim().isNotEmpty)
              ? detail.businessCity!.trim()
              : (widget.fallbackCity?.trim().isNotEmpty == true
                    ? widget.fallbackCity!.trim()
                    : null));

    final String? country =
        (detail?.country != null && detail!.country!.trim().isNotEmpty)
        ? detail.country!.trim()
        : ((detail?.businessCountry != null &&
                  detail!.businessCountry!.trim().isNotEmpty)
              ? detail.businessCountry!.trim()
              : (widget.fallbackCountry?.trim().isNotEmpty == true
                    ? widget.fallbackCountry!.trim()
                    : null));

    final String? category =
        ((detail?.businessSubCategory != null &&
            detail!.businessSubCategory!.trim().isNotEmpty)
        ? detail.businessSubCategory!.trim()
        : ((detail?.businessType != null &&
                  detail!.businessType!.trim().isNotEmpty)
              ? detail.businessType!.trim()
              : ((widget.fallbackCategory != null &&
                        widget.fallbackCategory!.trim().isNotEmpty)
                    ? widget.fallbackCategory!.trim()
                    : null)));

    final memberMap = {
      'id': widget.userId.isNotEmpty ? widget.userId : (detail?.id ?? ''),
      'displayName': name,
      'profilePhotoUrl': avatar,
      'cityName': city,
      'country': country,
      'designation': designation,
      'companyName': company,
      'category': category,
      'isVerified': detail != null
          ? (detail.membershipStatus == 'active' ||
                detail.membershipStatus == 'verified')
          : false,
      'lifeImpactedCount': detail?.lifeImpactedCount ?? 0,
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColor.backgroundSecondary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.cardBorder.withValues(alpha: 0.5)),
      ),
      child: PeerDetailsTile(
        member: memberMap,
        action: const SizedBox.shrink(),
        onTap: () {
          final targetId = widget.userId.isNotEmpty
              ? widget.userId
              : (detail?.id ?? '');
          if (targetId.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MemberProfileScreen(
                  memberId: targetId,
                  displayName: name.isNotEmpty ? name : null,
                ),
              ),
            );
          }
        },
      ),
    );
  }
}
