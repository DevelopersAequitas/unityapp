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
import '../widgets/join_circle_tab_view.dart';
import '../widgets/join_circle_error_state.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';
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
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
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
    super.build(context);
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double horizontalPadding = scaleFor(16);
    final double verticalPadding = scaleFor(16);

    return PopScope(
      canPop: !_isSearching && widget.isNestedTab,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_isSearching) {
          setState(() {
            _isSearching = false;
            _searchController.clear();
          });
          context.read<CirclesBloc>().add(const SearchCirclesEvent(''));
        } else {
          await _onWillPop();
        }
      },
      child: Container(
        decoration: BoxDecoration(gradient: AppColor.screenGradient),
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
                child: NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification notification) {
                    if (notification is OverscrollNotification && notification.depth == 0) {
                      final parentState = context.findAncestorStateOfType<MainLayoutScreenState>();
                      final parentController = parentState?.pageController;
                      if (parentController != null && parentController.hasClients) {
                        final page = parentController.page;
                        if (page != null && page == page.roundToDouble()) {
                          if (notification.overscroll < -2.0) {
                            parentController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          } else if (notification.overscroll > 2.0) {
                            parentController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                        }
                      }
                    }
                    return false;
                  },
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildMyCirclesTab(
                        scaleFor,
                        horizontalPadding,
                        verticalPadding,
                      ),
                      JoinCircleTabView(
                        scaleFor: scaleFor,
                        horizontalPadding: horizontalPadding,
                        verticalPadding: verticalPadding,
                        searchController: _searchController,
                      ),
                    ],
                  ),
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
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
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
                      decoration: InputDecoration(
                        hintText: AppConfigService.instance.translate(
                          'search_circles',
                          AppEnvironment.product == Product.fampreneur
                              ? 'Search chapters...'
                              : 'Search circles...',
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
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
          : Text(
              AppConfigService.instance.translate(
                'my_circle',
                AppEnvironment.product == Product.fampreneur
                    ? 'My Chapter'
                    : 'My Circle',
              ),
            ),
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
          return JoinCircleErrorState(
            errorMessage: state.message,
            onRetry: () => context.read<CirclesBloc>().add(
              const FetchCirclesDataEvent(silent: false),
            ),
            scaleFor: scaleFor,
            horizontalPadding: horizontalPadding,
          );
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
      final bool isFem = AppEnvironment.product == Product.fampreneur;
      return CirclesEmptyState(
        title: AppConfigService.instance.translate(
          'join_first_circle',
          isFem ? 'Join Your First Chapter' : 'Join Your First Circle',
        ),
        subtext: AppConfigService.instance.translate(
          'join_first_circle_desc',
          isFem
              ? 'You haven\'t joined any chapters yet. Explore and join a chapter to start connecting with peers.'
              : 'You haven\'t joined any circles yet. Explore and join a circle to start connecting with peers.',
        ),
        buttonText: AppConfigService.instance.translate(
          'join_circle',
          isFem ? 'Join a Chapter' : 'Join a Circle',
        ),
        icon: Iconsax.layer,
        scaleFor: scaleFor,
        horizontalPadding: horizontalPadding,
        onTap: () => _tabController.animateTo(1),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(
        vertical: verticalPadding,
      ).copyWith(bottom: verticalPadding + scaleFor(100)),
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
              final s = r.status.toLowerCase();
              return s == 'approved' ||
                  p == 'paid' ||
                  p == 'success' ||
                  p == 'completed';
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
