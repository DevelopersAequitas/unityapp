import 'dart:async';
import 'package:flutter/material.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated;
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/services/api_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/widgets/animated_pay_now_button.dart';
import 'package:unity/widgets/premium_package_bottom_sheet.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class CircleJoinRequestsScreen extends StatefulWidget {
  /// 0 = Activities, 1 = Request Status
  final int initialTab;

  const CircleJoinRequestsScreen({super.key, this.initialTab = 0});

  @override
  State<CircleJoinRequestsScreen> createState() =>
      _CircleJoinRequestsScreenState();
}

class _CircleJoinRequestsScreenState extends State<CircleJoinRequestsScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final CircleService _circleService = CircleService();
  late TabController _tabController;
  List<CircleJoinRequest> _requests = const [];
  List<CircleModel> _circles = const [];
  bool _isRequestsLoading = true;
  bool _isCirclesLoading = true;
  String? _requestsError;
  String? _circlesError;
  Timer? _refreshTimer;
  bool _hasLaunchedCheckout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialIndex = widget.initialTab.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: initialIndex,
    );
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
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      if (_hasLaunchedCheckout) {
        _hasLaunchedCheckout = false;
        
        // Show overlay loader while processing webhook update
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColor.buttonbackgroundcolor,
                ),
              ),
            ),
          );
        }

        // Call the webhook to sync membership status
        await ApiService().triggerZohoWebhook();

        // Wait for backend processing
        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          Navigator.pop(context); // Close loader
        }
      }

      _loadRequests(silent: true);
      _loadCircles(silent: true);
      _startAutoRefresh();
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
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCircles({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isCirclesLoading = true;
        _circlesError = null;
      });
    }
    try {
      final items = await _circleService.fetchFeaturedCircles();
      if (!mounted) return;
      setState(() {
        _circles = items;
        _isCirclesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _circlesError = 'Failed to load circles';
        _isCirclesLoading = false;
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _requestsError = 'Failed to load join requests';
        _isRequestsLoading = false;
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

  List<CircleJoinRequest> get _pendingRequests {
    return _requests
    // Only show requests that are still pending AND not fully paid.
    .where((r) {
      final status = r.status.toLowerCase();
      final payment = r.paymentStatus.toLowerCase();
      final isPending = status.startsWith('pending');
      final isPaid =
          payment == 'paid' || payment == 'success' || payment == 'completed';
      return isPending && !isPaid;
    }).toList();
  }

  void _showPackageDetails(BuildContext context, String circleId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColor.buttonbackgroundcolor,
          ),
        ),
      ),
    );
    final package = await _circleService.fetchCirclePackage(circleId);
    if (!context.mounted) return;
    Navigator.pop(context); // close loader

    if (package != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => PremiumPackageBottomSheet(
          package: package,
          enableCheckout: true,
          onCheckoutLaunched: () {
            setState(() {
              _hasLaunchedCheckout = true;
            });
          },
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load package details.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(title: Text('Circle Join Requests')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColor.backgroundDark,
                borderRadius: BorderRadius.circular(24),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor,
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: AppColor.textSecondary,
                labelStyle: AppTypography.label,
                unselectedLabelStyle: AppTypography.label.withColor(
                  AppColor.textSecondary,
                ),
                tabs: const [
                  Tab(text: 'Activities'),
                  Tab(text: 'Request Status'),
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
                children: [_buildCirclesTab(), _buildStatusTab()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCirclesTab() {
    if (_isCirclesLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColor.buttonbackgroundcolor,
          ),
        ),
      );
    }
    if (_circlesError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: AppColor.error),
              const SizedBox(height: 12),
              Text(
                _circlesError!,
                style: AppTypography.body.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_circles.isEmpty) {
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
                Text('No circles found', style: AppTypography.title),
                const SizedBox(height: 4),
                Text(
                  'Circles available for you will appear here.',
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
      padding: const EdgeInsets.all(16),
      itemCount: _circles.length,
      itemBuilder: (context, i) {
        final circle = _circles[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: ListTile(
              title: Text(circle.name, style: AppTypography.cardTitle),
              subtitle: Text(
                circle.tagline,
                style: AppTypography.caption.withColor(AppColor.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.push(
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
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusTab() {
    if (_isRequestsLoading) {
      return Center(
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
              Icon(Icons.error_outline, size: 48, color: AppColor.error),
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

    final visible = _pendingRequests;
    if (visible.isEmpty) {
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
      padding: const EdgeInsets.all(16),
      itemCount: visible.length,
      itemBuilder: (context, i) {
        final r = visible[i];
        final statusColor = _statusColor(r.status);
        final isPaid =
            r.paymentStatus.toLowerCase() == 'paid' ||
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
                color: Colors.black.withValues(alpha: 0.04),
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
                        color: statusColor.withValues(alpha: 0.1),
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
                  children: [
                    Text(
                      'Payment: ${r.paymentStatus.isEmpty ? 'N/A' : r.paymentStatus}',
                      style: AppTypography.caption.withColor(
                        AppColor.textTertiary,
                      ),
                    ),
                    if (needsFee && !isPaid)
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
}
