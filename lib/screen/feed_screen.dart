import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/circle_join_requests_screen.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/animated_pay_now_button.dart';
import 'package:unity/widgets/premium_package_bottom_sheet.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // This screen represents the "Circles" quick-access entry from Home,
  // not the bottom‑nav "My Circles" tab, so keep Home selected.
  int   _currentIndex = 0;
  DateTime? _lastBackPressTime;
  final TextEditingController _searchController = TextEditingController();
  final List<CircleModel> _circles = [];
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
    _loadCircles();
    _loadRequests();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        _loadCircles(silent: true);
        _loadRequests(silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _loadCircles(silent: true);
        _loadRequests(silent: true);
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
      final circles = await _circleService.fetchFeaturedCircles();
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
          valueColor: AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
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
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        // FeedScreen IS the circles page — tapping "My Circles" again just stays here.
        // For premium users, My Circles means MyActivity; navigate there.
        () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (!AccessControlService.isFreePeer) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const MyActivityScreen(),
              ),
            );
          }
        }();
        // Free peers are already on the circles listing — do nothing.
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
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
    // From the Circles screen, always go back to the Home screen
    // instead of closing the app directly.
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }

    // We handled navigation manually, so prevent the default pop.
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
    final List<CircleModel> filteredCircles = query.isEmpty
        ? _circles
        : _circles
            .where((c) =>
                c.name.toLowerCase().contains(query) ||
                c.tagline.toLowerCase().contains(query))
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
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          toolbarHeight: scaleFor(70),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColor.primary, size: 20),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            },
          ),
          title: Text(
            'Explore Circles',
            style: AppTypography.headingMedium.copyWith(
              color: AppColor.textHeading,
              letterSpacing: -0.5,
              fontSize: scaleFor(20),
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                scaleFor(8),
                horizontalPadding,
                scaleFor(4),
              ),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC), // match scaffold background, remove line feel
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColor.textSecondary,
                  labelStyle: AppTypography.label,
                  unselectedLabelStyle:
                      AppTypography.label.withColor(AppColor.textSecondary),
                  tabs: const [
                    Tab(text: 'Circles'),
                    Tab(text: 'Requests'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await Future.wait([_loadCircles(), _loadRequests()]);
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
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),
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
      return _buildShimmerLoader(
        scaleFor,
        horizontalPadding,
        verticalPadding,
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              scaleFor(4),
              horizontalPadding,
              scaleFor(4),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Find circles by name or interest',
                  hintStyle:
                      AppTypography.bodyMedium.withColor(Colors.grey.shade400),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColor.primary,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: scaleFor(16),
                    vertical: scaleFor(14),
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
                      child: Icon(Icons.search_off_rounded,
                          size: scaleFor(48), color: Colors.grey.shade300),
                    ),
                    SizedBox(height: scaleFor(16)),
                    Text(
                      'No circles found',
                      style: AppTypography.title.bold
                          .withColor(Colors.grey.shade700),
                    ),
                    SizedBox(height: scaleFor(4)),
                    Text(
                      'Try checking your spelling or\nsearching for a broader category.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall
                          .withColor(Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              scaleFor(2),
              horizontalPadding,
              horizontalPadding + scaleFor(40),
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final circle = filteredCircles[index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: scaleFor(8)),
                    child: _buildCircleCard(
                      circle,
                      scaleFor,
                      index,
                    ),
                  );
                },
                childCount: filteredCircles.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRequestsTab(double horizontalPadding) {
    if (_isRequestsLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor:
              AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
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
      return !(payment == 'paid' || payment == 'success' || payment == 'completed');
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
                Text(
                  'No requests here yet',
                  style: AppTypography.title,
                ),
                const SizedBox(height: 4),
                Text(
                  'Your circle join requests will appear in this list.',
                  style:
                      AppTypography.body.withColor(AppColor.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 16),
      itemCount: unpaidOrPending.length,
      itemBuilder: (context, i) {
        final r = unpaidOrPending[i];
        final statusColor = _statusColor(r.status);
        final isPaid = r.paymentStatus.toLowerCase() == 'paid' ||
            r.paymentStatus.toLowerCase() == 'success' ||
            r.paymentStatus.toLowerCase() == 'completed';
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
                            r.circleName.isNotEmpty
                                ? r.circleName
                                : 'Circle',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Requested on ${_formatDate(r.requestedAt)}',
                            style: AppTypography.caption
                                .withColor(AppColor.textSecondary),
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
                        style: AppTypography.captionSmall
                            .withColor(statusColor),
                      ),
                    ),
                  ],
                ),
                if (r.reasonForJoining.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Reason for joining',
                    style: AppTypography.labelSmall
                        .withColor(AppColor.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.reasonForJoining,
                    style: AppTypography.body,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Payment: ${r.paymentStatus.isEmpty ? 'N/A' : r.paymentStatus}',
                      style: AppTypography.caption
                          .withColor(AppColor.textTertiary),
                    ),
                    if (needsFee && !isPaid)
                      AnimatedPayNowButton(
                        onPressed: () => _showPackageDetails(context, r.circleId),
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

  Widget _buildCircleCard(CircleModel circle, double Function(double) scaleFor, int index) {
    final icon = _getIcon(circle.icon);

    // Treat circles with a PAID join request as joined for UI purposes.
    final hasPaidJoin = _requests.any((r) =>
        r.circleId == circle.id &&
        (r.paymentStatus.toLowerCase() == 'paid' ||
            r.paymentStatus.toLowerCase() == 'success' ||
            r.paymentStatus.toLowerCase() == 'completed'));
    final isJoinedEffective = circle.isJoined || hasPaidJoin;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await AccessControlService.refreshFromServerIfPossible();
            if (AccessControlService.isFreePeer && !isJoinedEffective) {
              showSubscriptionBottomSheet(context);
              return;
            }
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CircleDetailsScreen(
                  // If payment is already done, treat this as joined
                  // so that member profiles and circle content are accessible.
                  circle: circle.copyWith(isJoined: isJoinedEffective),
                ),
              ),
            );
            _loadCircles();
            _loadRequests();
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.all(scaleFor(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Professional Icon Container
                    Container(
                      width: scaleFor(48),
                      height: scaleFor(48),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: AppColor.primary, size: scaleFor(24)),
                    ),
                    SizedBox(width: scaleFor(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            circle.name,
                            style: AppTypography.title.bold.copyWith(
                              color: AppColor.textHeading,
                              fontSize: scaleFor(16),
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: scaleFor(2)),
                          Row(
                            children: [
                              Icon(Icons.people_alt_rounded, size: 14, color: AppColor.textSecondary),
                              SizedBox(width: 4),
                              Text(
                                '${circle.memberCount} members',
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(width: 12),
                              Icon(Icons.history_rounded, size: 14, color: AppColor.textSecondary),
                              SizedBox(width: 4),
                              Text(
                                circle.activityFrequency,
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: scaleFor(16)),
                // Tagline / Description - No Cutoff!
                Text(
                  circle.tagline.isEmpty ? 'Connect and collaborate with professionals in this circle.' : circle.tagline,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textBody,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: scaleFor(16)),
                // Unified Action Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (isJoinedEffective)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColor.successLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_rounded, color: AppColor.success, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              'Joined',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColor.success,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_requests.any((r) => r.circleId == circle.id && r.status.toLowerCase().contains('pending')))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColor.warning.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.hourglass_top_rounded, color: AppColor.warning, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              'Request Sent',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColor.warning,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const _JoinNowBadge(),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(6)),
                      decoration: BoxDecoration(
                        color: AppColor.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Explore Details',
                            style: AppTypography.labelSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: scaleFor(8)),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 18),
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerContainer(
            width: scaleFor(64),
            height: scaleFor(64),
            borderRadius: 20,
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
                  width: double.infinity,
                  height: scaleFor(14),
                  borderRadius: 4,
                ),
                SizedBox(height: scaleFor(12)),
                Row(
                  children: [
                    ShimmerContainer(
                      width: scaleFor(80),
                      height: scaleFor(20),
                      borderRadius: 8,
                    ),
                    SizedBox(width: scaleFor(8)),
                    ShimmerContainer(
                      width: scaleFor(60),
                      height: scaleFor(20),
                      borderRadius: 8,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinNowBadge extends StatefulWidget {
  const _JoinNowBadge();

  @override
  State<_JoinNowBadge> createState() => _JoinNowBadgeState();
}

class _JoinNowBadgeState extends State<_JoinNowBadge> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColor.primaryUltraLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColor.primary.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withOpacity(0.1),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, color: AppColor.primary, size: 14),
            const SizedBox(width: 4),
            Text(
              'Join Now',
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
