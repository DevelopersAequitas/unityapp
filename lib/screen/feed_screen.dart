import 'dart:async';
import 'package:flutter/material.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/marquee_text.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated;
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/screen/complete_profile_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/animated_pay_now_button.dart';
import 'package:unity/widgets/premium_package_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';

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
  bool _isSearching = false;
  final List<CircleModel> _circles = [];
  final List<CircleModel> _myCircles = [];
  Set<String> _myCircleIds = <String>{};
  final CircleService _circleService = CircleService();
  final ProfileService _profileService = ProfileService();
  bool _isLoading = true;
  String? _userCity;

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
      if (mounted && !_tabController.indexIsChanging) {
        setState(() {}); // Only rebuild once settled
      }
    });

    _searchController.addListener(() {
      if (mounted) setState(() {});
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
      _loadUserProfile(silent: silent),
    ]);
  }

  Future<void> _loadUserProfile({bool silent = false}) async {
    try {
      final res = await _profileService.getProfile();
      if (res['success'] == true && res['data'] != null) {
        if (mounted) {
          setState(() {
            final cityData = res['data']['city'];
            String fullCity = '';
            if (cityData is Map) {
              fullCity = cityData['name']?.toString() ?? '';
            } else {
              fullCity = cityData?.toString() ?? '';
            }
            // Only keep the first part before any comma (e.g., "Ahmedabad, Gujarat" -> "Ahmedabad")
            _userCity = fullCity.split(',').first.trim();
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _refreshAll(silent: true);
        _startAutoRefresh();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _refreshTimer?.cancel();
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
        appBar: SharedAppBar(
          title: _isSearching
              ? Container(
                  height: 42,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textPrimary,
                    ),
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
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                )
              : Text(
                  'My Circles',
                  style: AppTypography.h3.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
          canShowBack: false,
          actions: [
            IconButton(
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _searchController.clear();
                  }
                });
              },
              icon: Icon(
                _isSearching ? Iconsax.close_circle : Iconsax.search_normal_1,
                color: _isSearching ? AppColor.error : AppColor.textPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 10,
              ),
              decoration: const BoxDecoration(color: Colors.white),
              child: Container(
                height: 54,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(27),
                ),
                child: AnimatedBuilder(
                  animation: _tabController.animation!,
                  builder: (context, child) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSegmentedTab(0, 'City Circle'),
                        _buildSegmentedTab(1, 'Global'),
                      ],
                    );
                  },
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
                    _buildCityCircleTab(
                      scaleFor,
                      horizontalPadding,
                      verticalPadding,
                      filteredCircles,
                    ),
                    _buildGlobalCircleTab(
                      scaleFor,
                      horizontalPadding,
                      verticalPadding,
                      filteredCircles,
                    ),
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

  Widget _buildSegmentedTab(int index, String label, {int? count}) {
    // Use animation value for real-time fluidity during swipes
    final isSelected = _tabController.animation!.value.round() == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _tabController.animateTo(index);
          setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppColor.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColor.primary.withOpacity(0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: AppTypography.label.copyWith(
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withOpacity(0.2)
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF475569),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCityCircleTab(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    List<CircleModel> filteredCircles,
  ) {
    if (_isLoading) {
      return _buildShimmerLoader(scaleFor, horizontalPadding, verticalPadding);
    }

    // 1. Check if user has selected a city
    if (_userCity == null || _userCity!.isEmpty) {
      return _buildEmptyCityState(
        'Select City First',
        'Please update your city in your profile to see local circles near you.',
        'Update Profile',
        Icons.location_off_rounded,
        scaleFor,
        horizontalPadding,
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CompleteProfileScreen(),
            ),
          );
          _refreshAll();
        },
      );
    }

    // 2. Filter circles based on city
    final userCity = _userCity!.trim().toLowerCase();
    final cityCircles = filteredCircles.where((c) {
      final circleCity = c.cityName.toLowerCase().trim();
      final founderLocation = c.founderCity.toLowerCase().trim();

      return circleCity == userCity ||
          circleCity.contains(userCity) ||
          founderLocation.contains(userCity);
    }).toList();

    if (cityCircles.isEmpty) {
      if (_searchController.text.isNotEmpty) {
        return _buildNoResultsState(scaleFor);
      }
      return _buildLeadershipPrompt(scaleFor, horizontalPadding);
    }

    final joinedCircles = cityCircles
        .where((c) => _myCircleIds.contains(c.id))
        .toList(growable: false);
    final remainingCircles = cityCircles
        .where((c) => !_myCircleIds.contains(c.id))
        .toList(growable: false);

    return _buildCirclesList(
      joinedCircles,
      remainingCircles,
      scaleFor,
      horizontalPadding,
      verticalPadding,
      'Circles in ${_capitalize(_userCity!)}',
    );
  }

  Widget _buildGlobalCircleTab(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    List<CircleModel> filteredCircles,
  ) {
    if (_isLoading) {
      return _buildShimmerLoader(scaleFor, horizontalPadding, verticalPadding);
    }

    if (filteredCircles.isEmpty && _searchController.text.isNotEmpty) {
      return _buildNoResultsState(scaleFor);
    }

    final joinedCircles = filteredCircles
        .where((c) => _myCircleIds.contains(c.id))
        .toList(growable: false);
    final remainingCircles = filteredCircles
        .where((c) => !_myCircleIds.contains(c.id))
        .toList(growable: false);

    return _buildCirclesList(
      joinedCircles,
      remainingCircles,
      scaleFor,
      horizontalPadding,
      verticalPadding,
      'Global Circles',
    );
  }

  Widget _buildCirclesList(
    List<CircleModel> joinedCircles,
    List<CircleModel> remainingCircles,
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
    String title,
  ) {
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
          SliverToBoxAdapter(child: sectionHeader('Recommended for you')),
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
    );
  }

  Widget _buildEmptyCityState(
    String title,
    String subtext,
    String buttonText,
    IconData icon,
    double Function(double) scaleFor,
    double horizontalPadding, {
    required VoidCallback onTap,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: scaleFor(64), color: Colors.grey.shade300),
            SizedBox(height: scaleFor(16)),
            Text(
              title,
              style: AppTypography.title.bold.withColor(AppColor.textHeading),
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              subtext,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
            ),
            SizedBox(height: scaleFor(24)),
            ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadershipPrompt(
    double Function(double) scaleFor,
    double horizontalPadding,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(horizontalPadding),
      child: Column(
        children: [
          SizedBox(height: scaleFor(40)),
          _buildPromptCard(
            'Don’t wait for a circle… create one.',
            'Apply for Leadership',
            'Become a Circle Founder or Industry Leader and build your city ecosystem.',
            Icons.auto_awesome_rounded,
            scaleFor,
          ),
        ],
      ),
    );
  }

  Widget _buildPromptCard(
    String title,
    String subtitle,
    String? subtext,
    IconData icon,
    double Function(double) scaleFor,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(scaleFor(20)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primary.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LeadershipInterestFormScreen(),
            ),
          );
        },
        child: Column(
          children: [
            Icon(icon, size: scaleFor(32), color: AppColor.primary),
            SizedBox(height: scaleFor(12)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.bold.withColor(
                AppColor.textHeading,
              ),
            ),
            SizedBox(height: scaleFor(4)),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.medium.withColor(AppColor.primary),
            ),
            if (subtext != null) ...[
              SizedBox(height: scaleFor(8)),
              Text(
                subtext,
                textAlign: TextAlign.center,
                style: AppTypography.captionSmall.withColor(
                  AppColor.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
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
            if (!mounted) return;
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
            if (!mounted) return;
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
                          Row(
                            children: [
                              Flexible(
                                child: MarqueeText(
                                  text: circle.name,
                                  style: AppTypography.title.bold.copyWith(
                                    color: AppColor.textHeading,
                                    fontSize: scaleFor(17),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (circle.activityFrequency.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.event_repeat_rounded,
                                  size: 14,
                                  color: AppColor.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Row(
                                  children: [
                                    Text(
                                      _capitalize(circle.activityFrequency),
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.textSecondary,
                                        fontSize: scaleFor(13),
                                      ),
                                    ),
                                    Text(
                                      ' • ${circle.memberCount} Members',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.textSecondary,
                                        fontSize: scaleFor(13),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Detailed info line: Status, Founder, Rank, Stage
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMiniInfoTag(
                        circle.type.isNotEmpty
                            ? _capitalize(circle.type)
                            : 'Active',
                        AppColor.primary.withOpacity(0.1),
                        AppColor.primary,
                        scaleFor,
                      ),
                      const SizedBox(width: 8),
                      _buildMiniInfoTag(
                        circle.founderName.isNotEmpty
                            ? 'Founder: ${circle.founderName}'
                            : 'Unity Circle',
                        Colors.grey.shade100,
                        AppColor.textSecondary,
                        scaleFor,
                      ),
                      if (circle.medalRank.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildMiniInfoTag(
                          circle.medalRank,
                          const Color(0xFFFEF3C7),
                          const Color(0xFF92400E),
                          scaleFor,
                        ),
                      ],
                      if (circle.stage.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildMiniInfoTag(
                          'Stage: ${circle.stage}',
                          const Color(0xFFF3E8FF),
                          const Color(0xFF6B21A8),
                          scaleFor,
                        ),
                      ],
                    ],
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
                    PrimaryPillButton(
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
                      label: 'View Circle',
                      textStyle: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: scaleFor(12),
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

  Widget _buildNoResultsState(double Function(double) scaleFor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: scaleFor(80),
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text('No circles found', style: AppTypography.h3),
          const SizedBox(height: 8),
          Text(
            'Try different search terms',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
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

  Widget _buildMiniInfoTag(
    String label,
    Color bgColor,
    Color textColor,
    double Function(double) scaleFor,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(8),
        vertical: scaleFor(4),
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: scaleFor(10),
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
