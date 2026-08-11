import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/shared_widgets/platform_back_button.dart';
import '../../domain/entities/circle_category_status_entity.dart';

class CircleCategoryStatusScreen extends StatefulWidget {
  final String circleName;
  final List<ClosedCategoryEntity> closedCategories;
  final List<OpenCategoryNodeEntity> openCategories;
  final bool isSelectionMode;
  final ValueChanged<OpenCategoryNodeEntity>? onCategorySelected;

  const CircleCategoryStatusScreen({
    super.key,
    required this.circleName,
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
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
    final openLevel4Count = _getOpenLevel4Count(widget.openCategories);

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
                    Tab(text: 'Closed (${widget.closedCategories.length})'),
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
    final filtered = widget.closedCategories.where((cat) {
      if (_searchQuery.isEmpty) return true;
      final nameMatch = cat.name.toLowerCase().contains(_searchQuery);
      final occupantNameMatch =
          cat.occupiedBy?.userName.toLowerCase().contains(_searchQuery) ??
          false;
      final companyMatch =
          cat.occupiedBy?.companyName.toLowerCase().contains(_searchQuery) ??
          false;
      return nameMatch || occupantNameMatch || companyMatch;
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty
              ? 'No closed categories.'
              : 'No closed categories match "$_searchQuery"',
          style: AppTypography.body.copyWith(color: AppColor.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final cat = filtered[index];
        final occupant = cat.occupiedBy;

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
                  // Container(
                  //   padding: const EdgeInsets.all(6),
                  //   decoration: BoxDecoration(
                  //     color: Colors.red.withValues(alpha: 0.1),
                  //     shape: BoxShape.circle,
                  //   ),
                  //   child: const Icon(
                  //     Icons.lock_rounded,
                  //     size: 16,
                  //     color: Colors.red,
                  //   ),
                  // ),
                  // const SizedBox(width: 10),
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
              if (occupant != null && occupant.userId.isNotEmpty) ...[
                const SizedBox(height: 10),
                _OccupantMemberTile(
                  userId: occupant.userId,
                  fallbackName: occupant.userName,
                  fallbackCompany: occupant.companyName,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildOpenCategoriesView() {
    final allLevel4Nodes = _collectLevel4Nodes(widget.openCategories);
    final filtered = allLevel4Nodes.where((node) {
      if (_searchQuery.isEmpty) return true;
      return node.name.toLowerCase().contains(_searchQuery);
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty
              ? 'No open categories available.'
              : 'No open categories match "$_searchQuery"',
          style: AppTypography.body.copyWith(color: AppColor.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final node = filtered[index];

        return InkWell(
          onTap: widget.isSelectionMode
              ? () {
                  if (widget.onCategorySelected != null) {
                    widget.onCategorySelected!(node);
                  }
                  Navigator.of(context).pop(node);
                }
              : null,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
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
                ),
                const SizedBox(width: 8),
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
                    widget.isSelectionMode ? 'Select' : 'Open',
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
}

class _OccupantMemberTile extends StatefulWidget {
  final String userId;
  final String fallbackName;
  final String fallbackCompany;

  const _OccupantMemberTile({
    required this.userId,
    required this.fallbackName,
    required this.fallbackCompany,
  });

  @override
  State<_OccupantMemberTile> createState() => _OccupantMemberTileState();
}

class _OccupantMemberTileState extends State<_OccupantMemberTile> {
  MemberDetail? _memberDetail;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMemberDetails();
  }

  Future<void> _fetchMemberDetails() async {
    try {
      final service = ConnectionService();
      final detail = await service.getMemberDetail(widget.userId);
      if (mounted) {
        setState(() {
          _memberDetail = detail;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColor.backgroundSecondary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final memberObj =
        _memberDetail ??
        {
          'id': widget.userId,
          'displayName': widget.fallbackName,
          'companyName': widget.fallbackCompany,
        };

    return Container(
      decoration: BoxDecoration(
        color: AppColor.backgroundSecondary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.cardBorder.withValues(alpha: 0.5)),
      ),
      child: PeerDetailsTile(
        member: memberObj,
        action: const SizedBox.shrink(),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(
                memberId: widget.userId,
                displayName: widget.fallbackName.isNotEmpty
                    ? widget.fallbackName
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
