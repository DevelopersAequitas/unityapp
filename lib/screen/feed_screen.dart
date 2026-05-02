import 'dart:async';
import 'package:flutter/material.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated;
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/animated_pay_now_button.dart';
import 'package:unity/widgets/premium_package_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FeedScreen extends StatefulWidget {
  final bool isNestedTab;
  const FeedScreen({super.key, this.isNestedTab = false});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Bottom-nav item index 3 is "My Circle" and maps to this screen.
  int _currentIndex = 3;
  DateTime? _lastBackPressTime;
  final TextEditingController _searchController = TextEditingController();
  final List<CircleModel> _circles = [];
  final List<CircleModel> _myCircles = [];
  Set<String> _myCircleIds = <String>{};
  final CircleService _circleService = CircleService();
  bool _isLoading = true;

  late TabController _tabController;
  List<CircleJoinRequest> _requests = const [];
  bool _isRequestsLoading = false;
  String? _requestsError;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _refreshAll();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        _refreshAll(silent: true);
      }
    });
  }

  Future<void> _refreshAll({bool silent = false}) async {
    await Future.wait([
      _loadCircles(silent: silent),
      _loadMyCircles(silent: silent),
      _loadRequests(silent: silent),
    ]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _refreshAll(silent: true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCircles({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final circles = await _circleService.fetchAllCircles();
      if (!mounted) return;
      setState(() {
        _circles
          ..clear()
          ..addAll(circles);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _circles.clear();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMyCircles({bool silent = false}) async {
    try {
      final circles = await _circleService.fetchMyCircles();
      if (!mounted) return;
      setState(() {
        _myCircles
          ..clear()
          ..addAll(circles);
        _myCircleIds = circles.map((c) => c.id).toSet();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _myCircles.clear();
        _myCircleIds = <String>{};
      });
    }
  }

  List<CircleModel> _combinedCirclesForDisplay() {
    final Map<String, CircleModel> byId = {for (final c in _circles) c.id: c};

    // My circles first (preserve API order), then all others.
    final List<CircleModel> result = [];
    final Set<String> seen = <String>{};

    for (final c in _myCircles) {
      final CircleModel value = byId[c.id] ?? c;
      if (seen.add(value.id)) result.add(value);
    }
    for (final c in _circles) {
      if (seen.add(c.id)) result.add(c);
    }
    return result;
  }

  Future<void> _loadRequests({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isRequestsLoading = true;
        _requestsError = null;
      });
    }

    try {
      final items = await _circleService.fetchMyJoinRequests();
      if (!mounted) return;
      setState(() {
        _requests = items;
        _isRequestsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _requests = const [];
        _isRequestsLoading = false;
        _requestsError = 'Failed to load join requests';
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Color _statusColor(String status) {
    final lower = status.toLowerCase();
    if (lower.startsWith('pending')) {
      return AppColor.warning;
    }
    if (lower.startsWith('approved')) {
      return AppColor.success;
    }
    if (lower.startsWith('rejected') || lower.contains('reject')) {
      return AppColor.error;
    }
    return AppColor.textSecondary;
  }

  void _showPackageDetails(BuildContext context, String circleId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColor.buttonbackgroundcolor,
          ),
        ),
      ),
    );
    final package = await _circleService.fetchCirclePackage(circleId);
    if (!mounted) return;
    Navigator.pop(context); // close loader

    if (package != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => PremiumPackageBottomSheet(package: package),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load package details.')),
      );
    }
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      showActivitiesBottomSheet(context);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainLayoutScreen(initialIndex: index),
      ),
      (route) => false,
    );
  }

  Color _getBannerColor(String color) {
    switch (color) {
      case 'purple':
        return AppColor.buttonbackgroundcolor;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'dark':
        return Colors.grey.shade800;
      default:
        return AppColor.buttonbackgroundcolor;
    }
  }

  IconData _getIcon(String icon) {
    switch (icon) {
      case 'design':
        return Icons.palette;
      case 'flame':
        return Icons.local_fire_department;
      case 'nature':
        return Icons.eco;
      case 'project':
        return Icons.work;
      case 'book':
        return Icons.book;
      default:
        return Icons.circle;
    }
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
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;

    // Responsive scaling
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double horizontalPadding = scaleFor(16);
    final double verticalPadding = scaleFor(16);
    final double titleFontSize = scaleFor(20);

    // Filter circles based on search query
    final query = _searchController.text.trim().toLowerCase();
    final List<CircleModel> circlesForDisplay = _combinedCirclesForDisplay();
    final List<CircleModel> filteredCircles = query.isEmpty
        ? circlesForDisplay
        : circlesForDisplay
              .where(
                (c) =>
                    c.name.toLowerCase().contains(query) ||
                    c.tagline.toLowerCase().contains(query),
              )
              .toList();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // Delegate back-button handling to _onWillPop,
          // which will take the user to the Home screen.
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: SharedAppBar(title: Text('My Circles'), canShowBack: false),
        body: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: scaleFor(12),
              ),
              color: Colors.white,
              child: Container(
                height: scaleFor(50),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColor.textSecondary,
                  labelStyle: AppTypography.label.bold.copyWith(fontSize: scaleFor(14)),
                  unselectedLabelStyle: AppTypography.label.medium.copyWith(fontSize: scaleFor(14)),
                  tabs: [
                    const Tab(text: 'Circles'),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Requests'),
                          if (_requests.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _tabController.index == 1
                                    ? Colors.white.withOpacity(0.2)
                                    : AppColor.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _requests.length.toString(),
                                style: TextStyle(
                                  color: _tabController.index == 1
                                      ? Colors.white
                                      : AppColor.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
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
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await _refreshAll();
                },
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCirclesTab(
                      scaleFor,
                      horizontalPadding,
                      verticalPadding,
                      filteredCircles,
                    ),
                    _buildRequestsTab(horizontalPadding),
                  ],
                ),
              ),
            ),
          ],
        ),
        // bottomNavigationBar: widget.isNestedTab
        //     ? null
        //     : BottomNavBar(currentIndex: _currentIndex, onTap: _onTabTapped),
      ),
    );
  }

  Widget _buildCirclesTab(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    List<CircleModel> filteredCircles,
  ) {
    if (_isLoading) {
      return _buildShimmerLoader(scaleFor, horizontalPadding, verticalPadding);
    }

    final joinedCircles = filteredCircles
        .where((c) => _myCircleIds.contains(c.id))
        .toList(growable: false);
    final remainingCircles = filteredCircles
        .where((c) => !_myCircleIds.contains(c.id))
        .toList(growable: false);

    Widget sectionHeader(String title) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          scaleFor(16),
          scaleFor(6),
          scaleFor(16),
          scaleFor(10),
        ),
        child: Text(
          title,
          style: AppTypography.title.bold.copyWith(
            color: AppColor.textHeading,
            fontSize: scaleFor(16),
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              0,
              horizontalPadding,
              16,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: AppTypography.body,
                decoration: InputDecoration(
                  hintText: 'Find circles by name or interest',
                  hintStyle: AppTypography.bodySmall.withColor(
                    AppColor.textTertiary,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColor.primary,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColor.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColor.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColor.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (filteredCircles.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(scaleFor(24)),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.search_off_rounded,
                        size: scaleFor(48),
                        color: Colors.grey.shade300,
                      ),
                    ),
                    SizedBox(height: scaleFor(16)),
                    Text(
                      'No circles found',
                      style: AppTypography.title.bold.withColor(
                        Colors.grey.shade700,
                      ),
                    ),
                    SizedBox(height: scaleFor(4)),
                    Text(
                      'Try checking your spelling or\nsearching for a broader category.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.withColor(
                        Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          if (joinedCircles.isNotEmpty)
            SliverToBoxAdapter(child: sectionHeader('Joined circles')),
          if (joinedCircles.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(0, scaleFor(2), 0, scaleFor(8)),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final circle = joinedCircles[index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: scaleFor(8)),
                    child: _buildCircleCard(circle, scaleFor, index),
                  );
                }, childCount: joinedCircles.length),
              ),
            ),
          if (remainingCircles.isNotEmpty)
            SliverToBoxAdapter(child: sectionHeader('All circles')),
          if (remainingCircles.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(0, scaleFor(2), 0, scaleFor(40)),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final circle = remainingCircles[index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: scaleFor(8)),
                    child: _buildCircleCard(circle, scaleFor, index),
                  );
                }, childCount: remainingCircles.length),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildRequestsTab(double horizontalPadding) {
    if (_isRequestsLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColor.buttonbackgroundcolor,
          ),
        ),
      );
    }

    if (_requestsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColor.error),
              const SizedBox(height: 12),
              Text(
                _requestsError!,
                style: AppTypography.body.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Hide requests that are already fully paid from this tab.
    final unpaidOrPending = _requests.where((r) {
      final payment = r.paymentStatus.toLowerCase();
      return !(payment == 'paid' ||
          payment == 'success' ||
          payment == 'completed');
    }).toList();

    if (unpaidOrPending.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: AppColor.iconSecondary,
                ),
                const SizedBox(height: 12),
                Text('No requests here yet', style: AppTypography.title),
                const SizedBox(height: 4),
                Text(
                  'Your circle join requests will appear in this list.',
                  style: AppTypography.body.withColor(AppColor.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        16,
        horizontalPadding,
        16,
      ),
      itemCount: unpaidOrPending.length,
      itemBuilder: (context, i) {
        final r = unpaidOrPending[i];
        final statusColor = _statusColor(r.status);
        final needsFee =
            r.statusLabel.toLowerCase().contains('fee') ||
            r.statusLabel.toLowerCase().contains('free') ||
            r.status.toLowerCase().contains('fee');
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.circleName.isNotEmpty ? r.circleName : 'Circle',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Requested on ${_formatDate(r.requestedAt)}',
                            style: AppTypography.caption.withColor(
                              AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        r.displayStatus.isNotEmpty
                            ? r.displayStatus
                            : r.statusLabel,
                        style: AppTypography.captionSmall.withColor(
                          statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (r.reasonForJoining.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Reason for joining',
                    style: AppTypography.labelSmall.withColor(
                      AppColor.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(r.reasonForJoining, style: AppTypography.body),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment: ${r.paymentStatus.isEmpty ? 'N/A' : r.paymentStatus}',
                          style: AppTypography.caption.withColor(
                            AppColor.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    if (needsFee)
                      AnimatedPayNowButton(
                        onPressed: () =>
                            _showPackageDetails(context, r.circleId),
                      )
                    else
                      const SizedBox(),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCircleCard(
    CircleModel circle,
    double Function(double) scaleFor,
    int index,
  ) {
    final icon = _getIcon(circle.icon);

    // Business rule:
    // - Look at `/circle-join-requests/my` response for this circle.
    // - If *any* request for this circle has `payment_status` = paid/success/completed
    //   then we show "Joined" and remove restrictions.
    // - Otherwise (unpaid / empty / only pending), we treat it as NOT joined,
    //   even if the circle payload says isJoined/is_member.
    final circleRequests = _requests
        .where((r) => r.circleId == circle.id)
        .toList();
    final hasPaidJoin = circleRequests.any((r) {
      final p = r.paymentStatus.toLowerCase();
      return p == 'paid' || p == 'success' || p == 'completed';
    });
    final isJoinedByMembership =
        _myCircleIds.contains(circle.id) || circle.isJoined;
    final isJoinedEffective = hasPaidJoin || isJoinedByMembership;
    final isPending = _requests.any(
      (r) =>
          r.circleId == circle.id && r.status.toLowerCase().contains('pending'),
    );

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(8),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.divider.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await AccessControlService.refreshFromServerIfPossible();
            if (AccessControlService.isFreePeer && !isJoinedEffective) {
              showSubscriptionBottomSheet(context);
              return;
            }
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) {
                  final repository = CircleDetailsRepositoryImpl(
                    CircleDetailsRemoteDataSourceImpl(ApiService()),
                  );
                  return BlocProvider(
                    create: (context) => CircleDetailsBloc(
                      getCircleDetailsUseCase: GetCircleDetailsUseCase(
                        repository,
                      ),
                      getCircleMembersUseCase: GetCircleMembersUseCase(
                        repository,
                      ),
                      checkJoinRequestUseCase: CheckJoinRequestUseCase(
                        repository,
                      ),
                    ),
                    child: migrated.CircleDetailsScreen(
                      circleId: circle.id,
                      initialName: circle.name,
                    ),
                  );
                },
              ),
            );
            await _refreshAll();
          },
          child: Padding(
            padding: EdgeInsets.all(scaleFor(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: scaleFor(56),
                      height: scaleFor(56),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(scaleFor(8)),
                        child: Image.asset(
                          'assets/circlelogo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    SizedBox(width: scaleFor(16)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            circle.name,
                            style: AppTypography.title.bold.copyWith(
                              color: AppColor.textHeading,
                              fontSize: scaleFor(17),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: scaleFor(4)),
                          Row(
                            children: [
                              _buildCircleStat(
                                Icons.people_rounded,
                                '${circle.memberCount} members',
                                scaleFor,
                              ),
                              if (circle.activityFrequency.isNotEmpty) ...[
                                SizedBox(width: scaleFor(12)),
                                _buildCircleStat(
                                  Icons.access_time_rounded,
                                  circle.activityFrequency,
                                  scaleFor,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: scaleFor(16)),
                Text(
                  '${circle.cityState.isNotEmpty ? circle.cityState.split(',').first : 'National'} • ${circle.type.isNotEmpty ? circle.type : 'Circle'}',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    fontSize: scaleFor(13),
                  ),
                ),
                SizedBox(height: scaleFor(16)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (isJoinedEffective)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: scaleFor(10),
                          vertical: scaleFor(6),
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF166534),
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Joined',
                              style: AppTypography.labelSmall.copyWith(
                                color: const Color(0xFF166534),
                                fontWeight: FontWeight.bold,
                                fontSize: scaleFor(11),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (isPending)
                      _buildStatusBadge('PENDING', AppColor.warning, scaleFor)
                    else
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: scaleFor(10),
                          vertical: scaleFor(6),
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: AppColor.primary,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Join Now',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColor.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: scaleFor(11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ElevatedButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              final repository = CircleDetailsRepositoryImpl(
                                CircleDetailsRemoteDataSourceImpl(ApiService()),
                              );
                              return BlocProvider(
                                create: (context) => CircleDetailsBloc(
                                  getCircleDetailsUseCase:
                                      GetCircleDetailsUseCase(repository),
                                  getCircleMembersUseCase:
                                      GetCircleMembersUseCase(repository),
                                  checkJoinRequestUseCase:
                                      CheckJoinRequestUseCase(repository),
                                ),
                                child: migrated.CircleDetailsScreen(
                                  circleId: circle.id,
                                  initialName: circle.name,
                                ),
                              );
                            },
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: scaleFor(14),
                          vertical: scaleFor(8),
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Explore Details',
                            style: AppTypography.labelSmall.bold.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    String label,
    Color color,
    double Function(double) scaleFor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: scaleFor(10),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCircleStat(
    IconData icon,
    String label,
    double Function(double) scaleFor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: scaleFor(14), color: AppColor.textTertiary),
        SizedBox(width: scaleFor(4)),
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: AppColor.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildShimmerLoader(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              scaleFor(20),
              horizontalPadding,
              scaleFor(12),
            ),
            child: ShimmerContainer(
              width: double.infinity,
              height: scaleFor(120),
              borderRadius: 24,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: EdgeInsets.only(bottom: scaleFor(16)),
                child: _buildCircleCardShimmer(scaleFor),
              ),
              childCount: 4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCircleCardShimmer(double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerContainer(
                width: scaleFor(56),
                height: scaleFor(56),
                borderRadius: 14,
              ),
              SizedBox(width: scaleFor(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(
                      width: scaleFor(150),
                      height: scaleFor(18),
                      borderRadius: 4,
                    ),
                    SizedBox(height: scaleFor(8)),
                    ShimmerContainer(
                      width: scaleFor(80),
                      height: scaleFor(14),
                      borderRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: scaleFor(16)),
          ShimmerContainer(
            width: scaleFor(120),
            height: scaleFor(14),
            borderRadius: 4,
          ),
          SizedBox(height: scaleFor(16)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: scaleFor(80),
                height: scaleFor(32),
                borderRadius: 8,
              ),
              ShimmerContainer(
                width: scaleFor(120),
                height: scaleFor(36),
                borderRadius: 10,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JoinNowBadge extends StatelessWidget {
  const _JoinNowBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColor.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: AppColor.primary, size: 14),
          const SizedBox(width: 4),
          Text(
            'Recommended',
            style: AppTypography.labelSmall.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
