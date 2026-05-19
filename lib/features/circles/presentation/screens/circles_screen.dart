import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/main_layout_screen.dart';
import '../bloc/circles_bloc.dart';
import '../bloc/circles_event.dart';
import '../bloc/circles_state.dart';
import '../bloc/circle_join_request_bloc.dart';
import '../widgets/circles_tab_bar.dart';
import '../widgets/circle_card.dart';
import '../widgets/circles_empty_state.dart';
import '../widgets/circle_request_form_migrated.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/circles/domain/usecases/get_circle_categories_usecase.dart';
import 'package:unity/features/circles/domain/usecases/get_sub_categories_usecase.dart';
import 'package:unity/features/circles/domain/usecases/submit_join_request_usecase.dart';
import 'package:unity/features/circles/data/repositories_impl/circle_repository_impl.dart';
import 'package:unity/features/circles/data/datasources/circle_remote_data_source.dart';
import 'package:unity/services/api_service.dart';

class CirclesScreen extends StatefulWidget {
  final bool isNestedTab;
  const CirclesScreen({super.key, this.isNestedTab = false});

  @override
  State<CirclesScreen> createState() => _CirclesScreenState();
}

class _CirclesScreenState extends State<CirclesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });

    _searchController.addListener(() {
      context.read<CirclesBloc>().add(
        SearchCirclesEvent(_searchController.text),
      );
    });

    context.read<CirclesBloc>().add(const FetchCirclesDataEvent());
  }

  @override
  void dispose() {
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
      onPopInvoked: (didPop) async {
        if (!didPop) {
          await _onWillPop();
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
          ),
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
                    // Tab 2: Join a Circle
                    BlocProvider(
                      create: (context) {
                        final repository = CircleRepositoryImpl(
                          CircleRemoteDataSourceImpl(ApiService()),
                        );
                        return CircleJoinRequestBloc(
                          getCategoriesUseCase: GetCircleCategoriesUseCase(
                            repository,
                          ),
                          getSubCategoriesUseCase: GetSubCategoriesUseCase(
                            repository,
                          ),
                          submitJoinRequestUseCase: SubmitJoinRequestUseCase(
                            repository,
                          ),
                        );
                      },
                      child: CircleRequestFormMigrated(scaleFor: scaleFor),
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
    return AppBar(
      backgroundColor: AppColor.background,
      elevation: 0,
      title: _isSearching
          ? _buildSearchField()
          : Text(
              'Circles',
              style: AppTypography.h3.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
      actions: [
        // IconButton(
        //   onPressed: () {
        //     setState(() {
        //       _isSearching = !_isSearching;
        //       if (!_isSearching) {
        //         _searchController.clear();
        //       }
        //     });
        //   },
        //   icon: Icon(
        //     _isSearching ? Iconsax.close_circle : Iconsax.search_normal_1,
        //     color: _isSearching ? AppColor.error : AppColor.textPrimary,
        //     size: 24,
        //   ),
        // ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 42,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: AppTypography.bodyMedium.copyWith(color: AppColor.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search circles...',
          hintStyle: AppTypography.bodyMedium.copyWith(
            color: AppColor.textTertiary,
          ),
          prefixIcon: const Icon(
            Iconsax.search_normal_1,
            color: AppColor.textTertiary,
            size: 18,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Iconsax.close_circle,
                    color: AppColor.textTertiary,
                    size: 16,
                  ),
                  onPressed: () => _searchController.clear(),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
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
                const FetchCirclesDataEvent(silent: true),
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
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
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
            const FetchCirclesDataEvent(silent: true),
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
}
