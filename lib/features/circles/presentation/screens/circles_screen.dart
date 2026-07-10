import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/screen/main_layout_screen.dart';
import '../bloc/circles_bloc.dart';
import '../bloc/circles_event.dart';
import '../bloc/circles_state.dart';
import '../widgets/circles_tab_bar.dart';
import '../widgets/circle_card.dart';
import '../widgets/circles_empty_state.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_dialog.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/features/circles/domain/entities/circle_entity.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class CirclesScreen extends StatefulWidget {
  final bool isNestedTab;
  final ValueNotifier<int?>? subTabNotifier;
  const CirclesScreen({
    super.key,
    this.isNestedTab = false,
    this.subTabNotifier,
  });

  @override
  State<CirclesScreen> createState() => _CirclesScreenState();
}

class _CirclesScreenState extends State<CirclesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  int _selectedJoinSubTab = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });

    _searchController.addListener(() {
      if (mounted) {
        setState(() {});
      }
      context.read<CirclesBloc>().add(
        SearchCirclesEvent(_searchController.text),
      );
    });

    context.read<CirclesBloc>().add(const FetchCirclesDataEvent());
    widget.subTabNotifier?.addListener(_onSubTabNotifierChanged);
  }

  void _onSubTabNotifierChanged() {
    final val = widget.subTabNotifier?.value;
    if (val != null && mounted) {
      _tabController.animateTo(val);
    }
  }

  @override
  void didUpdateWidget(CirclesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabNotifier != widget.subTabNotifier) {
      oldWidget.subTabNotifier?.removeListener(_onSubTabNotifierChanged);
      widget.subTabNotifier?.addListener(_onSubTabNotifierChanged);
    }
  }

  @override
  void dispose() {
    widget.subTabNotifier?.removeListener(_onSubTabNotifierChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (context.mounted && !widget.isNestedTab) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainLayoutScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double horizontalPadding = scaleFor(16);
    final double verticalPadding = scaleFor(16);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          if (_isSearching) {
            setState(() {
              _isSearching = false;
              _searchController.clear();
            });
            context.read<CirclesBloc>().add(
              const SearchCirclesEvent(''),
            );
          } else {
            await _onWillPop();
          }
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: AppColor.screenGradient,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: _buildAppBar(),
          body: Column(
            children: [
              CirclesTabBar(
                tabController: _tabController,
                scaleFor: scaleFor,
                horizontalPadding: horizontalPadding,
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMyCirclesTab(
                      scaleFor,
                      horizontalPadding,
                      verticalPadding,
                    ),
                    _buildJoinCircleTab(
                      scaleFor,
                      horizontalPadding,
                      verticalPadding,
                    ),
                  ],
                ),
              ),
              SizedBox(height: scaleFor(30)),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return SharedAppBar(
      useRoundedCorners: false,
      isTransparent: true,
      title: _isSearching
          ? Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF1F5F9),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
                    Iconsax.search_normal_1,
                    color: Colors.grey,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search circles...',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (val) {
                        setState(() {});
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _searchController.clear();
                        _isSearching = false;
                      });
                      context.read<CirclesBloc>().add(
                        const SearchCirclesEvent(''),
                      );
                    },
                    child: const Icon(
                      Icons.close,
                      color: Colors.grey,
                      size: 18,
                    ),
                  ),
                ],
              ),
            )
          : const Text('My Circle'),
      canShowBack: !widget.isNestedTab,
      automaticallyImplyLeading: !widget.isNestedTab,
      actions: _isSearching
          ? null
          : [
              IconButton(
                icon: const Icon(
                  Iconsax.search_normal_1,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _isSearching = true;
                  });
                },
              ),
            ],
    );
  }

  Widget _buildMyCirclesTab(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        if (state is CirclesLoading) {
          return _buildShimmerLoader(scaleFor, horizontalPadding);
        } else if (state is CirclesSuccess) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<CirclesBloc>().add(
                const FetchCirclesDataEvent(silent: true, forceRefresh: true),
              );
            },
            child: _buildCirclesList(
              state,
              scaleFor,
              horizontalPadding,
              verticalPadding,
            ),
          );
        } else if (state is CirclesError) {
          return Center(child: Text(state.message));
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCirclesList(
    CirclesSuccess state,
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    if (state.filteredCircles.isEmpty) {
      if (state.searchQuery.isNotEmpty) {
        return CirclesNoResultsState(scaleFor: scaleFor);
      }
      return CirclesEmptyState(
        title: 'Join Your First Circle',
        subtext:
            'You haven\'t joined any circles yet. Explore and join a circle to start connecting with peers.',
        buttonText: 'Join a Circle',
        icon: Iconsax.layer,
        scaleFor: scaleFor,
        horizontalPadding: horizontalPadding,
        onTap: () => _tabController.animateTo(1),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: verticalPadding).copyWith(
        bottom: verticalPadding + scaleFor(100),
      ),
      itemCount: state.filteredCircles.length,
      itemBuilder: (context, index) {
        final circle = state.filteredCircles[index];
        final isPending = state.joinRequests.any(
          (r) =>
              r.circleId == circle.id &&
              r.status.toLowerCase().startsWith('pending'),
        );
        final isJoinedEffective =
            circle.isJoined ||
            state.myCircles.any((c) => c.id == circle.id) ||
            state.joinRequests.any((r) {
              if (r.circleId != circle.id) return false;
              final p = r.paymentStatus.toLowerCase();
              return p == 'paid' || p == 'success' || p == 'completed';
            });

        return CircleCard(
          circle: circle,
          isJoinedEffective: isJoinedEffective,
          isPending: isPending,
          scaleFor: scaleFor,
          onRefresh: () => context.read<CirclesBloc>().add(
            const FetchCirclesDataEvent(silent: true, forceRefresh: true),
          ),
        );
      },
    );
  }

  // Removed _buildJoinCircleTab as it's now handled by BlocProvider in TabBarView

  Widget _buildShimmerLoader(
    double Function(double) scaleFor,
    double horizontalPadding,
  ) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
      itemCount: 4,
      itemBuilder: (context, index) => Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: scaleFor(8),
        ),
        child: Container(
          height: scaleFor(120),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ShimmerContainer(
            width: double.infinity,
            height: scaleFor(120),
            borderRadius: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildJoinCircleTab(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        if (state is CirclesLoading) {
          return _buildShimmerLoader(scaleFor, horizontalPadding);
        } else if (state is CirclesSuccess) {
          final query = _searchController.text.trim().toLowerCase();
          final List<CircleEntity> allCirclesToJoin = state.allCircles.where((circle) {
            // 1. Filter out already joined circles
            final isJoinedEffective =
                circle.isJoined ||
                state.myCircles.any((c) => c.id == circle.id) ||
                state.joinRequests.any((r) {
                  if (r.circleId != circle.id) return false;
                  final p = r.paymentStatus.toLowerCase();
                  return p == 'paid' || p == 'success' || p == 'completed';
                });
            if (isJoinedEffective) return false;

            // 2. Filter by search query
            if (query.isNotEmpty) {
              final matchesName = circle.name.toLowerCase().contains(query);
              final matchesCity = circle.cityName.toLowerCase().contains(query);
              final matchesTagline = circle.tagline.toLowerCase().contains(query);
              return matchesName || matchesCity || matchesTagline;
            }
            return true;
          }).toList();

          // 3. Filter by selected sub-tab
          final List<CircleEntity> circlesToJoin = allCirclesToJoin.where((circle) {
            final typeLower = circle.type.toLowerCase();
            final isIndustry = typeLower.contains('industry');
            final isInterest = typeLower.contains('interest');

            if (_selectedJoinSubTab == 0) {
              return isIndustry;
            } else if (_selectedJoinSubTab == 1) {
              return isInterest;
            } else {
              return !isIndustry && !isInterest;
            }
          }).toList();

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: scaleFor(10),
                ),
                child: Container(
                  height: scaleFor(44),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColor.backgroundSecondary,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColor.borderLight,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildJoinSubTab(0, 'Industry Specific', scaleFor),
                      _buildJoinSubTab(1, 'Interest Specific', scaleFor),
                      _buildJoinSubTab(2, 'Other', scaleFor),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    context.read<CirclesBloc>().add(
                      const FetchCirclesDataEvent(silent: true, forceRefresh: true),
                    );
                  },
                  child: circlesToJoin.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(height: scaleFor(100)),
                            Center(
                              child: Text(
                                'No circles available to join',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: EdgeInsets.symmetric(vertical: verticalPadding).copyWith(
                            bottom: verticalPadding + scaleFor(100),
                          ),
                          itemCount: circlesToJoin.length,
                          itemBuilder: (context, index) {
                            final circle = circlesToJoin[index];
                            final isPending = state.joinRequests.any(
                              (r) =>
                                  r.circleId == circle.id &&
                                  r.status.toLowerCase().startsWith('pending'),
                            );

                            return Container(
                              margin: EdgeInsets.symmetric(
                                horizontal: horizontalPadding,
                                vertical: scaleFor(6),
                              ),
                              padding: EdgeInsets.all(scaleFor(16)),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          circle.name,
                                          style: AppTypography.title.bold.copyWith(
                                            color: AppColor.textHeading,
                                            fontSize: scaleFor(15),
                                          ),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: scaleFor(6),
                                          runSpacing: scaleFor(6),
                                          children: [
                                            if (circle.ranking.isNotEmpty)
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: scaleFor(8),
                                                  vertical: scaleFor(3),
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColor.warningLight,
                                                  borderRadius: BorderRadius.circular(scaleFor(6)),
                                                ),
                                                child: Text(
                                                  circle.ranking,
                                                  style: TextStyle(
                                                    color: AppColor.warning,
                                                    fontSize: scaleFor(10),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            if (circle.founderName.isNotEmpty)
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: scaleFor(8),
                                                  vertical: scaleFor(3),
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColor.backgroundLight,
                                                  borderRadius: BorderRadius.circular(scaleFor(6)),
                                                  border: Border.all(
                                                    color: AppColor.borderLight,
                                                    width: 0.5,
                                                  ),
                                                ),
                                                child: Text(
                                                  'Founder: ${circle.founderName}',
                                                  style: TextStyle(
                                                    color: AppColor.textSecondary,
                                                    fontSize: scaleFor(10),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              )
                                            else
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: scaleFor(8),
                                                  vertical: scaleFor(3),
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColor.backgroundLight,
                                                  borderRadius: BorderRadius.circular(scaleFor(6)),
                                                  border: Border.all(
                                                    color: AppColor.borderLight,
                                                    width: 0.5,
                                                  ),
                                                ),
                                                child: Text(
                                                  'Unity Circle',
                                                  style: TextStyle(
                                                    color: AppColor.textSecondary,
                                                    fontSize: scaleFor(10),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            if (circle.type.isNotEmpty)
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: scaleFor(8),
                                                  vertical: scaleFor(3),
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColor.primaryUltraLight,
                                                  borderRadius: BorderRadius.circular(scaleFor(6)),
                                                ),
                                                child: Text(
                                                  circle.type[0].toUpperCase() + circle.type.substring(1).toLowerCase(),
                                                  style: TextStyle(
                                                    color: AppColor.primary,
                                                    fontSize: scaleFor(10),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (circle.tagline.isNotEmpty) ...[
                                          SizedBox(height: scaleFor(6)),
                                          Text(
                                            circle.tagline,
                                            style: AppTypography.bodySmall.copyWith(
                                              color: AppColor.textSecondary,
                                              fontSize: scaleFor(12),
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: scaleFor(12)),
                                  if (isPending)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: scaleFor(12),
                                        vertical: scaleFor(6),
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColor.warning.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'Pending',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColor.warning,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  else
                                    ElevatedButton(
                                      onPressed: () => _triggerJoinFlow(context, circle),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColor.primary,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: scaleFor(16),
                                          vertical: scaleFor(8),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: Text(
                                        'Join',
                                        style: AppTypography.button.copyWith(
                                          fontSize: scaleFor(12),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        } else if (state is CirclesError) {
          return Center(child: Text(state.message));
        }
        return const SizedBox.shrink();
      },
    );
  }

  Future<void> _triggerJoinFlow(BuildContext context, CircleEntity circle) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) {
        await showSubscriptionBottomSheet(context);
      }
      return;
    }
    if (!context.mounted) return;
    final defaultCat = circle.categories.isNotEmpty ? circle.categories.first : null;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BlocProvider(
        create: (dialogContext) =>
            CircleJoinBloc(CircleJoinRepositoryImpl(ApiService()))..add(
              FetchCategoriesEvent(
                circle.id,
                defaultSectorName: defaultCat != null
                    ? (defaultCat['category_name'] ?? defaultCat['name'])?.toString()
                    : null,
                defaultSectorId: defaultCat != null
                    ? int.tryParse(defaultCat['id']?.toString() ?? '')
                    : null,
              ),
            ),
        child: CircleJoinDialog(circleId: circle.id),
      ),
    );

    if (result == true) {
      if (context.mounted) {
        context.read<CirclesBloc>().add(const FetchCirclesDataEvent(silent: true, forceRefresh: true));
        AppSnackBar.showSuccess(context, 'Circle join request submitted successfully.');
      }
    }
  }

  Widget _buildJoinSubTab(int index, String label, double Function(double) scaleFor) {
    final isSelected = _selectedJoinSubTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedJoinSubTab = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(
                    color: AppColor.borderLight,
                    width: 0.5,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? AppColor.primary : AppColor.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                fontSize: scaleFor(12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
