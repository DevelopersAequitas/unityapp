import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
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
    this.closedCategories = const [],
    required this.openCategories,
    this.isSelectionMode = false,
    this.onCategorySelected,
  });

  @override
  State<CircleCategoryStatusScreen> createState() =>
      _CircleCategoryStatusScreenState();
}

class _CircleCategoryStatusScreenState
    extends State<CircleCategoryStatusScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late List<OpenCategoryNodeEntity> _openCategories;

  @override
  void initState() {
    super.initState();
    _openCategories = List.from(widget.openCategories);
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
      final open = await repo.getOpenCategories(widget.circleId!);
      if (mounted) {
        setState(() {
          _openCategories = open;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
        ),
      ),
      body: _buildOpenCategoriesView(),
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
