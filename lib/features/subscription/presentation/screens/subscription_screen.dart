// ignore_for_file: use_null_aware_elements
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_bloc.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';
import 'package:unity/features/subscription/presentation/widgets/phone_input_dialog.dart';
import 'package:unity/features/subscription/presentation/widgets/premium_features_list.dart';
import 'package:unity/features/subscription/presentation/widgets/postpaid_plan_card.dart';
import 'package:unity/features/subscription/presentation/widgets/billing_logs_tab.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/razorpay_payment_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/screen/main_layout_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  final void Function(String planCode)? onPurchased;
  final bool hideMonthlyPlans;
  final bool isPostApproval;

  const SubscriptionScreen({
    super.key,
    this.onPurchased,
    this.hideMonthlyPlans = false,
    this.isPostApproval = false,
  });

  static Route<void> route({
    void Function(String planCode)? onPurchased,
    bool hideMonthlyPlans = false,
    bool isPostApproval = false,
  }) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) =>
            SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(
          onPurchased: onPurchased,
          hideMonthlyPlans: hideMonthlyPlans,
          isPostApproval: isPostApproval,
        ),
      ),
    );
  }

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  late final ValueNotifier<String?> _selectedPlanCodeNotifier;
  final RazorpayPaymentService _razorpayService = RazorpayPaymentService();
  List<SubscriptionHistory>? _cachedHistory;
  bool _hasLaunchedCheckout = false;
  Map<String, dynamic>? _liveProfileMap;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedPlanCodeNotifier = ValueNotifier<String?>(null);
    _liveProfileMap = MembersCacheService.instance.currentUserProfile;
    _refreshProfileData();
  }

  Future<void> _refreshProfileData() async {
    try {
      final apiService = ApiService();
      final response = await apiService.get('/profile', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        Map<String, dynamic> userData = {};
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'];
          userData = data is Map<String, dynamic> ? Map<String, dynamic>.from(data) : Map<String, dynamic>.from(decoded);
        }
        await AccessControlService.initFromProfile(userData);
        if (mounted) {
          setState(() {
            _liveProfileMap = userData;
          });
        }
      }
    } catch (_) {}
    await AccessControlService.refreshFromServerIfPossible();
    final prof = await MembersCacheService.instance.getCurrentUserProfile(forceRefresh: true);
    if (mounted) {
      setState(() {
        _liveProfileMap ??= prof;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _selectedPlanCodeNotifier.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  void _handleBackOrSkipPress() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColor.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(Icons.help_outline_rounded, color: AppColor.primary, size: 24),
            const SizedBox(width: 8),
            Text(
              'Start Free Trial?',
              style: AppTypography.h3.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'You can explore all features of ${AppEnvironment.appName} free for 3 days without making any payment right now.',
          style: AppTypography.bodySmall.copyWith(
            color: AppColor.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Stay on Plans',
              style: AppTypography.button.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: AppColor.textOnPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _startFreeTrialAndProceed();
            },
            child: Text(
              'Start Free Trial',
              style: AppTypography.button.copyWith(
                color: AppColor.textOnPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startFreeTrialAndProceed() async {
    final authStorage = AuthStorage();
    await AccessControlService.startFreeTrial(days: 3);
    await authStorage.setCompletedPostApprovalOffer(true);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    AppSnackBar.showSuccess(
      context,
      'Your 3-day free trial is active! Welcome to ${AppEnvironment.appName}.',
    );
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MainLayoutScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isFampreneur = AppEnvironment.product == Product.fampreneur;

    if (widget.isPostApproval) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBackOrSkipPress();
        },
        child: Scaffold(
          backgroundColor: AppColor.postpaidBg,
          appBar: AppBar(
            backgroundColor: AppColor.background,
            elevation: 0.5,
            automaticallyImplyLeading: false,
            title: Text(
              'Choose Your Plan',
              style: AppTypography.h3.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              TextButton(
                onPressed: _startFreeTrialAndProceed,
                child: Text(
                  'Skip (3-Day Trial)',
                  style: TextStyle(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
            listener: _handleStateListener,
            builder: (context, state) {
              if (state is SubscriptionPlansLoaded) {
                _cachedHistory = state.history;
              }

              final plans = _getPlansFromState(state);
              final isLoading = state is SubscriptionLoading;
              final isCheckingOut =
                  state is SubscriptionCheckoutLoading ||
                  state is PaymentVerifyingState;

              final history = _cachedHistory;
              final profileMap =
                  _liveProfileMap ?? MembersCacheService.instance.currentUserProfile;

              final activeSubscription = _findActiveHistory(history);
              final activePlan = _resolveActivePlan(
                plans: plans,
                activeSub: activeSubscription,
                profileMap: profileMap,
              );

              if (plans.isNotEmpty) {
                if (activePlan != null) {
                  if (_selectedPlanCodeNotifier.value != activePlan.code) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _selectedPlanCodeNotifier.value = activePlan.code;
                    });
                  }
                } else if (_selectedPlanCodeNotifier.value == null) {
                  final initialCode = _getMiddlePlanCode(plans);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _selectedPlanCodeNotifier.value = initialCode;
                  });
                }
              }

              return Stack(
                children: [
                  _buildUpgradePlansTab(
                    plans: plans,
                    activePlan: activePlan,
                    activeSubscription: activeSubscription,
                    profileMap: profileMap,
                    isLoading: isLoading,
                  ),
                  if (isCheckingOut)
                    Container(
                      color: AppColor.overlayLight,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text(
                              'Processing Membership...',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColor.postpaidBg,
        appBar: AppBar(
          backgroundColor: AppColor.background,
          elevation: 0.5,
          iconTheme: IconThemeData(color: AppColor.textPrimary),
          title: Text(
            'Subscription',
            style: AppTypography.h3.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            labelColor: AppColor.textPrimary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.textPrimary,
            labelStyle: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: AppTypography.bodyMedium,
            tabs: [
              const Tab(text: 'Plans'),
              Tab(text: isFampreneur ? 'My Invoices' : 'Billing Logs'),
            ],
          ),
        ),
        body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
          listener: _handleStateListener,
          builder: (context, state) {
            if (state is SubscriptionPlansLoaded) {
              _cachedHistory = state.history;
            }

            final plans = _getPlansFromState(state);
            final isLoading = state is SubscriptionLoading;
            final isCheckingOut =
                state is SubscriptionCheckoutLoading ||
                state is PaymentVerifyingState;

            final history = _cachedHistory;
            final profileMap =
                _liveProfileMap ?? MembersCacheService.instance.currentUserProfile;

            // Resolve active subscription and active plan
            final activeSubscription = _findActiveHistory(history);
            final activePlan = _resolveActivePlan(
              plans: plans,
              activeSub: activeSubscription,
              profileMap: profileMap,
            );

            if (plans.isNotEmpty) {
              if (activePlan != null) {
                if (_selectedPlanCodeNotifier.value != activePlan.code) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _selectedPlanCodeNotifier.value = activePlan.code;
                  });
                }
              } else if (_selectedPlanCodeNotifier.value == null) {
                final initialCode = _getMiddlePlanCode(plans);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _selectedPlanCodeNotifier.value = initialCode;
                });
              }
            }

            return TabBarView(
              children: [
                Stack(
                  children: [
                    _buildUpgradePlansTab(
                      plans: plans,
                      activePlan: activePlan,
                      activeSubscription: activeSubscription,
                      profileMap: profileMap,
                      isLoading: isLoading,
                    ),
                    if (isCheckingOut)
                      Container(
                        color: AppColor.overlayLight,
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text(
                                'Processing Membership...',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                BillingLogsTab(history: history, isLoading: isLoading),
              ],
            );
          },
        ),
      ),
    );
  }

  SubscriptionHistory? _findActiveHistory(List<SubscriptionHistory>? history) {
    if (history == null || history.isEmpty) return null;
    final activeList = history.where((h) {
      if (h.isCirclePayment) return false;
      final s = h.status.toLowerCase();
      final p = h.paymentStatus.toLowerCase();
      final isPaid = s == 'active' || s == 'paid' || p == 'success' || p == 'paid';
      if (!isPaid) return false;
      if (h.endsAt != null && h.endsAt!.isBefore(DateTime.now())) {
        return false;
      }
      return true;
    }).toList();

    if (activeList.isEmpty) return null;
    activeList.sort((a, b) {
      final aDate = a.endsAt ?? a.paidAt ?? a.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.endsAt ?? b.paidAt ?? b.startsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return activeList.first;
  }

  bool _isUserInFreeTrial(Map<String, dynamic>? profileMap) {
    // If user has a verified future paid membership end date (more than 7 days), they are NOT in a 3-day trial!
    if (AccessControlService.membershipEndsAt != null &&
        AccessControlService.membershipEndsAt!.isAfter(DateTime.now().toUtc())) {
      final days = AccessControlService.membershipEndsAt!.difference(DateTime.now().toUtc()).inDays;
      if (days > 7) return false;
    }

    if (AccessControlService.membershipPlanId != null &&
        AccessControlService.membershipPlanId!.isNotEmpty) {
      return false;
    }

    if (AccessControlService.isTrialActive) return true;
    final userMap = profileMap?['data'] is Map
        ? profileMap!['data'] as Map
        : (profileMap?['user'] is Map ? profileMap!['user'] as Map : profileMap);
    final status = (userMap?['membership_status'] ??
            profileMap?['membership_status'] ??
            userMap?['membership_status_label'] ??
            profileMap?['membership_status_label'] ??
            AccessControlService.membershipStatus ??
            '')
        .toString()
        .toLowerCase();
    if (status.contains('trial')) return true;
    if (userMap?['is_trial'] == true || profileMap?['is_trial'] == true) return true;
    return false;
  }

  SubscriptionPlan? _resolveActivePlan({
    required List<SubscriptionPlan> plans,
    required SubscriptionHistory? activeSub,
    required Map<String, dynamic>? profileMap,
  }) {
    if (plans.isEmpty) return null;

    // In post-approval mode, user has just been approved and has NOT purchased any plan yet.
    if (widget.isPostApproval) {
      return null;
    }

    final bool isTrial = _isUserInFreeTrial(profileMap);
    final bool hasPaidMembershipDate = AccessControlService.membershipEndsAt != null &&
        AccessControlService.membershipEndsAt!.isAfter(DateTime.now().toUtc());

    if (isTrial && activeSub == null && !hasPaidMembershipDate) {
      return null;
    }

    // 1. Extract live profile membership data (Source of Truth for Admin Panel changes)
    DateTime? liveEndsAt = AccessControlService.membershipEndsAt;
    DateTime? liveStartsAt = AccessControlService.membershipStartsAt;
    String? livePlanId = AccessControlService.membershipPlanId;
    String? livePlanCode = AccessControlService.zohoPlanCode;
    String? livePlanSlug;
    String? livePlanName;

    if (profileMap != null) {
      Map<String, dynamic> userMap = profileMap;
      if (userMap.containsKey('data') && userMap['data'] is Map) {
        userMap = Map<String, dynamic>.from(userMap['data'] as Map);
      }
      if (userMap.containsKey('user') && userMap['user'] is Map) {
        userMap = Map<String, dynamic>.from(userMap['user'] as Map);
      }

      liveEndsAt ??= membershipDateFromProfileMap(profileMap, isEnd: true);
      liveStartsAt ??= membershipDateFromProfileMap(profileMap, isEnd: false);

      final planObj = userMap['membership_plan'] ??
          profileMap['membership_plan'] ??
          userMap['plan'] ??
          profileMap['plan'] ??
          userMap['current_plan'] ??
          profileMap['current_plan'] ??
          userMap['active_plan'] ??
          profileMap['active_plan'] ??
          userMap['subscription']?['membership_plan'] ??
          userMap['subscription']?['plan'] ??
          userMap['current_subscription']?['membership_plan'] ??
          userMap['current_subscription']?['plan'] ??
          userMap['membership']?['membership_plan'] ??
          userMap['membership']?['plan'];
      final Map<String, dynamic>? planMap = planObj is Map ? Map<String, dynamic>.from(planObj) : null;

      livePlanId ??= (planMap?['id'] ??
              planMap?['plan_id'] ??
              userMap['membership_plan_id'] ??
              profileMap['membership_plan_id'] ??
              userMap['plan_id'] ??
              profileMap['plan_id'] ??
              userMap['current_plan_id'] ??
              profileMap['current_plan_id'] ??
              userMap['subscription']?['membership_plan_id'] ??
              userMap['subscription']?['plan_id'] ??
              userMap['current_subscription']?['membership_plan_id'] ??
              userMap['current_subscription']?['plan_id'] ??
              userMap['membership']?['membership_plan_id'] ??
              userMap['membership']?['plan_id'])
          ?.toString();

      livePlanSlug = (planMap?['slug'] ??
              userMap['plan_slug'] ??
              profileMap['plan_slug'] ??
              userMap['slug'] ??
              profileMap['slug'] ??
              userMap['membership_plan_slug'] ??
              profileMap['membership_plan_slug'] ??
              planMap?['plan_code'] ??
              planMap?['code'] ??
              userMap['plan_code'] ??
              profileMap['plan_code'] ??
              userMap['membership_plan_code'] ??
              profileMap['membership_plan_code'] ??
              userMap['zoho_plan_code'] ??
              profileMap['zoho_plan_code'] ??
              AccessControlService.zohoPlanCode)
          ?.toString();

      livePlanCode ??= (planMap?['plan_code'] ??
              planMap?['code'] ??
              userMap['plan_code'] ??
              profileMap['plan_code'] ??
              userMap['current_plan_code'] ??
              profileMap['current_plan_code'] ??
              userMap['zoho_plan_code'] ??
              profileMap['zoho_plan_code'])
          ?.toString();

      livePlanName = (planMap?['name'] ??
              planMap?['plan_name'] ??
              userMap['membership_plan_name'] ??
              profileMap['membership_plan_name'] ??
              userMap['plan_name'] ??
              profileMap['plan_name'] ??
              userMap['membership_status_label'] ??
              profileMap['membership_status_label'] ??
              userMap['membership_status'] ??
              profileMap['membership_status'] ??
              AccessControlService.membershipStatus)
          ?.toString();
    }

    // 2a. Match by live profile explicit plan ID
    if (livePlanId != null && livePlanId.isNotEmpty && livePlanId != 'null') {
      final normId = livePlanId.toLowerCase().trim();
      for (final p in plans) {
        if (p.id.isNotEmpty && p.id.toLowerCase().trim() == normId) return p;
        if (p.code.isNotEmpty && p.code.toLowerCase().trim() == normId) return p;
      }
    }

    // 2b. Match by explicit Slug or Code
    final targetSlugOrCode = (livePlanSlug ?? livePlanCode)?.toLowerCase().trim();
    if (targetSlugOrCode != null && targetSlugOrCode.isNotEmpty && targetSlugOrCode != 'null') {
      for (final p in plans) {
        final pSlug = p.slug.toLowerCase().trim();
        final pCode = p.code.toLowerCase().trim();
        if (pSlug == targetSlugOrCode || pCode == targetSlugOrCode) return p;
        if ((targetSlugOrCode.contains('legacy') || targetSlugOrCode.contains('60m') || targetSlugOrCode.contains('60_month')) &&
            (pSlug.contains('legacy') || p.durationMonths == 60)) {
          return p;
        }
        if ((targetSlugOrCode.contains('growth') || targetSlugOrCode.contains('24m') || targetSlugOrCode.contains('24_month') || targetSlugOrCode.contains('24month')) &&
            (pSlug.contains('growth') || p.durationMonths == 24)) {
          return p;
        }
        if ((targetSlugOrCode.contains('starter') || targetSlugOrCode.contains('12m') || targetSlugOrCode.contains('12_month') || targetSlugOrCode.contains('12month')) &&
            (pSlug.contains('starter') || p.durationMonths == 12)) {
          return p;
        }
        if ((targetSlugOrCode.contains('1m') || targetSlugOrCode.contains('1_month') || targetSlugOrCode.contains('1month')) &&
            (pSlug.contains('1m') || p.durationMonths == 1)) {
          return p;
        }
      }
    }

    // 2c. Match by Plan Name
    if (livePlanName != null && livePlanName.trim().isNotEmpty && livePlanName != 'null') {
      final normName = livePlanName.trim().toLowerCase();
      for (final p in plans) {
        final pName = p.name.trim().toLowerCase();
        if (pName == normName) return p;
      }
      for (final p in plans) {
        final pName = p.name.trim().toLowerCase();
        final pSlug = p.slug.trim().toLowerCase();
        if (normName.contains('legacy') && (pName.contains('legacy') || pSlug.contains('legacy') || p.durationMonths == 60)) {
          return p;
        }
        if (normName.contains('growth') && (pName.contains('growth') || pSlug.contains('growth') || p.durationMonths == 24)) {
          return p;
        }
        if (normName.contains('starter') && (pName.contains('starter') || pSlug.contains('starter') || p.durationMonths == 12)) {
          return p;
        }
        if ((normName.contains('60 month') || normName.contains('5 year')) && p.durationMonths == 60) return p;
        if ((normName.contains('24 month') || normName.contains('24m') || normName.contains('2 year')) && (p.durationMonths == 24 || pName.contains('2 year'))) return p;
        if ((normName.contains('12 month') || normName.contains('12m') || normName.contains('1 year') || normName.contains('annual')) && (p.durationMonths == 12 || pName.contains('1 year'))) return p;
        if ((normName.contains('1 month') || normName.contains('1m')) && p.durationMonths == 1) return p;
      }
    }

    // 2d. Match from active subscription history entry
    if (activeSub != null) {
      for (final p in plans) {
        if (p.id.isNotEmpty && activeSub.planId != null && activeSub.planId!.isNotEmpty && p.id.toLowerCase() == activeSub.planId!.toLowerCase()) {
          return p;
        }
        if (p.code.isNotEmpty && activeSub.planCode != null && activeSub.planCode!.isNotEmpty && p.code.toLowerCase() == activeSub.planCode!.toLowerCase()) {
          return p;
        }
        if (p.slug.isNotEmpty && activeSub.planSlug != null && activeSub.planSlug!.isNotEmpty && p.slug.toLowerCase() == activeSub.planSlug!.toLowerCase()) {
          return p;
        }
      }

      final subName = activeSub.planName.toLowerCase().trim();
      if (subName.isNotEmpty && subName != 'membership plan' && subName != 'fempreneur membership') {
        for (final p in plans) {
          final pName = p.name.toLowerCase().trim();
          final pSlug = p.slug.toLowerCase().trim();
          if (pName == subName) return p;
          if (subName.contains('legacy') && (pName.contains('legacy') || pSlug.contains('legacy') || p.durationMonths == 60)) return p;
          if (subName.contains('growth') && (pName.contains('growth') || pSlug.contains('growth') || p.durationMonths == 24)) return p;
          if (subName.contains('starter') && (pName.contains('starter') || pSlug.contains('starter') || p.durationMonths == 12)) return p;
          if ((subName.contains('60 month') || subName.contains('5 year')) && p.durationMonths == 60) return p;
          if ((subName.contains('24 month') || subName.contains('24m') || subName.contains('2 year')) && (p.durationMonths == 24 || pName.contains('2 year'))) return p;
          if ((subName.contains('12 month') || subName.contains('12m') || subName.contains('1 year')) && (p.durationMonths == 12 || pName.contains('12 month'))) return p;
          if ((subName.contains('1 month') || subName.contains('1m') || subName.contains('30 day')) &&
              (pName.contains('1 month') || p.durationMonths == 1) &&
              !pName.contains('12') && !pName.contains('24')) {
            return p;
          }
        }
      }
    }

    // 2e. Match by live profile dates (Admin panel updates change membership_ends_at)
    DateTime? effectiveEndsAt = liveEndsAt ?? activeSub?.endsAt;
    DateTime? effectiveStartsAt = liveStartsAt ?? activeSub?.startsAt;

    if (effectiveEndsAt != null) {
      final now = DateTime.now();
      final remainingDays = effectiveEndsAt.difference(now).inDays;
      final totalDays = effectiveStartsAt != null
          ? effectiveEndsAt.difference(effectiveStartsAt).inDays
          : remainingDays;

      if (remainingDays > -30) {
        if (totalDays >= 1400 || remainingDays > 750) {
          // 5-Year / 60-Month plan (Legacy Plan)
          for (final p in plans) {
            if (p.durationMonths == 60 || p.durationYears == 5 || p.name.toLowerCase().contains('legacy') || p.slug.toLowerCase().contains('legacy')) return p;
          }
        } else if (totalDays >= 500 || remainingDays > 380) {
          // 2-Year / 24-Month plan (Growth Plan)
          for (final p in plans) {
            if (p.durationMonths == 24 || p.durationYears == 2 || p.name.toLowerCase().contains('growth') || p.slug.toLowerCase().contains('growth') || p.name.toLowerCase().contains('2 year')) return p;
          }
        } else if (totalDays >= 60 || remainingDays > 35) {
          // 1-Year / 12-Month plan (Starter Plan)
          for (final p in plans) {
            if (p.durationMonths == 12 || p.durationYears == 1 || p.name.toLowerCase().contains('starter') || p.slug.toLowerCase().contains('starter') || p.name.toLowerCase().contains('1 year') || p.name.toLowerCase().contains('annual')) return p;
          }
        } else if (totalDays > 0 || (remainingDays <= 35 && remainingDays >= -30)) {
          // 1-Month plan
          for (final p in plans) {
            if (p.durationMonths == 1 || p.name.toLowerCase().contains('month')) return p;
          }
        }
      }
    }

    // 2f. Match by membership status string keyword
    final statusLabel = (AccessControlService.membershipStatus ?? livePlanName ?? '').toLowerCase();
    if (statusLabel.contains('legacy') || statusLabel.contains('5 year') || statusLabel.contains('60 month') || statusLabel.contains('60')) {
      for (final p in plans) {
        if (p.durationMonths == 60 || p.name.toLowerCase().contains('legacy') || p.slug.toLowerCase().contains('legacy')) return p;
      }
    }
    if (statusLabel.contains('growth') || statusLabel.contains('2 year') || statusLabel.contains('24 month') || statusLabel.contains('24')) {
      for (final p in plans) {
        if (p.durationMonths == 24 || p.name.toLowerCase().contains('growth') || p.slug.toLowerCase().contains('growth') || p.name.toLowerCase().contains('2 year')) return p;
      }
    }
    if (statusLabel.contains('starter') || statusLabel.contains('12 month') || statusLabel.contains('12m') || statusLabel.contains('1 year') || statusLabel.contains('annual')) {
      for (final p in plans) {
        if (p.durationMonths == 12 || p.name.toLowerCase().contains('starter') || p.slug.toLowerCase().contains('starter') || p.name.toLowerCase().contains('1 year')) return p;
      }
    }
    if (statusLabel.contains('1 month') || statusLabel.contains('monthly') || statusLabel.contains('30')) {
      for (final p in plans) {
        if (p.durationMonths == 1 || p.name.toLowerCase().contains('1 month') || p.name.toLowerCase().contains('monthly')) return p;
      }
    }

    // 3. Default Pro plan fallback
    final bool isUserProOrActive = AccessControlService.isPro ||
        hasPaidMembershipDate ||
        statusLabel.contains('active') ||
        statusLabel.contains('member') ||
        statusLabel.contains('subscribed');

    if (!isTrial && isUserProOrActive) {
      if (effectiveEndsAt != null) {
        final days = effectiveEndsAt.difference(DateTime.now()).inDays;
        SubscriptionPlan? closestPlan;
        int minDiff = 999999;
        for (final p in plans) {
          if (p.isFree || p.price == 0) continue;
          final diff = (p.durationDays - days).abs();
          if (diff < minDiff) {
            minDiff = diff;
            closestPlan = p;
          }
        }
        if (closestPlan != null) return closestPlan;
      }

      for (final p in plans) {
        if (p.durationMonths == 12 || p.name.toLowerCase().contains('starter') || p.name.toLowerCase().contains('12 month')) {
          return p;
        }
      }
      for (final p in plans) {
        if (!p.isFree && p.price > 0) return p;
      }
    }

    // 4. Fallback: Free Peer
    if (AccessControlService.isFreePeer && !isUserProOrActive) {
      for (final p in plans) {
        if (p.isFree || p.price == 0 || p.name.toLowerCase().contains('free') || p.name.toLowerCase().contains('lifetime')) {
          return p;
        }
      }
    }

    return null;
  }

  void _handleStateListener(
    BuildContext context,
    SubscriptionState state,
  ) async {
    if (state is PaymentOrderCreatedState) {
      final authStorage = AuthStorage();
      final phone = await authStorage.getUserPhone() ?? '';
      final email = await authStorage.getUserEmail() ?? '';

      _razorpayService.openCheckout(
        orderData: state.orderData,
        userMobileNumber: phone,
        userEmail: email,
        onSuccess: (response) {
          if (mounted &&
              response.orderId != null &&
              response.paymentId != null) {
            context.read<SubscriptionBloc>().add(
              VerifyPaymentEvent(
                razorpayOrderId: response.orderId!,
                razorpayPaymentId: response.paymentId!,
                razorpaySignature: response.signature ?? '',
              ),
            );
          }
        },
        onError: (response) {
          if (mounted) {
            AppSnackBar.showError(
              context,
              response.message ?? 'Payment failed or cancelled.',
            );
          }
        },
      );
    } else if (state is PaymentSuccessState) {
      final status =
          state.responseData['membership_status']?.toString() ?? 'Active';
      final expiry = state.responseData['membership_expiry']?.toString() ?? '';
      final subBloc = context.read<SubscriptionBloc>();

      await AccessControlService.initFromProfile(state.responseData);
      await AccessControlService.refreshFromServerIfPossible();
      if (widget.isPostApproval) {
        final authStorage = AuthStorage();
        await authStorage.setCompletedPostApprovalOffer(true);
      }
      if (!mounted) return;
      widget.onPurchased?.call(_selectedPlanCodeNotifier.value ?? '');

      subBloc.add(const FetchSubscriptionHistoryEvent());

      // ignore: use_build_context_synchronously
      showDialog(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Text(
                'Payment Verified!',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'Your membership is now active.\n\nStatus: $status${expiry.isNotEmpty ? '\nExpiry: $expiry' : ''}',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                if (widget.isPostApproval && mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          const MainLayoutScreen(),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                            return FadeTransition(opacity: animation, child: child);
                          },
                      transitionDuration: const Duration(milliseconds: 600),
                    ),
                    (route) => false,
                  );
                }
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else if (state is SubscriptionCheckoutSuccess) {
      final uri = Uri.tryParse(state.checkoutUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          _hasLaunchedCheckout = true;
          widget.onPurchased?.call(_selectedPlanCodeNotifier.value ?? '');
        } else if (mounted) {
          // ignore: use_build_context_synchronously
          AppSnackBar.showError(context, 'Unable to open checkout page.');
        }
      } else if (mounted) {
        // ignore: use_build_context_synchronously
        AppSnackBar.showError(
          // ignore: use_build_context_synchronously
          context,
          'No browser app available to open checkout page.',
        );
      }
    } else if (state is SubscriptionCheckoutError) {
      if (state.message.toLowerCase().contains('phone')) {
        final currentSelection = _selectedPlanCodeNotifier.value;
        if (currentSelection != null) {
          PhoneInputDialog.show(
            context,
            onSubmit: (phone) {
              context.read<SubscriptionBloc>().add(
                StartCheckoutEvent(currentSelection, phone: phone),
              );
            },
          );
        }
      } else {
        AppSnackBar.showError(context, state.message);
      }
    } else if (state is PaymentFailureState) {
      AppSnackBar.showError(context, state.message);
    } else if (state is SubscriptionError) {
      AppSnackBar.showError(context, state.message);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed && _hasLaunchedCheckout) {
      _hasLaunchedCheckout = false;

      // Show overlay loader while processing webhook update
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()),
        );
      }

      // Trigger Zoho webhook for old flow
      final apiService = ApiService();
      await apiService.triggerZohoWebhook();

      // Wait for backend processing
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.pop(context); // Close loader

        // Reload subscription info & history
        context.read<SubscriptionBloc>().add(
          const FetchSubscriptionPlansEvent(),
        );

        // Refresh local user permissions/membership status
        AccessControlService.refreshFromServerIfPossible();
      }
    }
  }

  Widget _buildPostApprovalHeader() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.primary.withValues(alpha: 0.12),
            AppColor.primary.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_rounded,
              color: AppColor.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Application Approved! 🎉',
                  style: AppTypography.h3.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Welcome to ${AppEnvironment.appName}! Select a membership plan to unlock all features, or start your 3-Day Free Trial below.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostApprovalTrialSection() {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.25),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color: AppColor.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Not ready to purchase right now?',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    Text(
                      'Start your 3-day free trial right now',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Enjoy full, unrestricted access to all features for 3 days. No upfront payment required.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColor.primary, width: 1.0),
              foregroundColor: AppColor.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _startFreeTrialAndProceed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_circle_outline_rounded, size: 20, color: AppColor.primary),
                const SizedBox(width: 8),
                Text(
                  'Start 3-Day Free Trial',
                  style: AppTypography.button.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColor.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrialActiveBanner() {
    final days = AccessControlService.trialDaysRemaining;
    final daysText = days > 1
        ? '$days Days Remaining'
        : (days == 1 ? 'Last Day of Trial' : 'Trial Active');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFDBEAFE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer_outlined,
              size: 22,
              color: Color(0xFF1D4ED8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '3-Day Free Trial Active',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        daysText,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose a membership plan below to continue enjoying full access without interruption when your trial ends.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF3B82F6),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _checkIfPlanIsActive({
    required SubscriptionPlan plan,
    required SubscriptionPlan? activePlan,
    required Map<String, dynamic>? profileMap,
  }) {
    if (widget.isPostApproval) return false;

    // A free trial user who has NOT purchased a paid plan has no active paid plan card
    final bool isTrial = _isUserInFreeTrial(profileMap);
    final activeSub = _findActiveHistory(_cachedHistory);
    final bool hasPaidMembershipDate = AccessControlService.membershipEndsAt != null &&
        AccessControlService.membershipEndsAt!.isAfter(DateTime.now().toUtc());

    if (isTrial && activeSub == null && !hasPaidMembershipDate) {
      return false;
    }

    if ((plan.isFree || plan.price == 0) &&
        (AccessControlService.isPro || hasPaidMembershipDate)) {
      return false;
    }

    final pSlug = plan.slug.toLowerCase().trim();
    final pCode = plan.code.toLowerCase().trim();
    final pName = plan.name.toLowerCase().trim();

    // 1. Check against activePlan resolved from profile & subscription history
    if (activePlan != null) {
      final aSlug = activePlan.slug.toLowerCase().trim();
      final aCode = activePlan.code.toLowerCase().trim();
      final aName = activePlan.name.toLowerCase().trim();

      if (plan.id.isNotEmpty && activePlan.id.isNotEmpty && plan.id == activePlan.id) {
        return true;
      }
      if (pSlug.isNotEmpty && aSlug.isNotEmpty && pSlug == aSlug) {
        return true;
      }
      if (pCode.isNotEmpty && aCode.isNotEmpty && pCode == aCode) {
        return true;
      }
      if (pName.isNotEmpty && aName.isNotEmpty && pName == aName) {
        return true;
      }
    }

    // 2. Direct fallback checks against live profile fields
    final userMap = profileMap?['data'] is Map
        ? profileMap!['data'] as Map
        : (profileMap?['user'] is Map ? profileMap!['user'] as Map : profileMap);

    final livePlanId = (userMap?['membership_plan_id'] ??
            profileMap?['membership_plan_id'] ??
            userMap?['plan_id'] ??
            profileMap?['plan_id'] ??
            userMap?['current_plan_id'] ??
            profileMap?['current_plan_id'] ??
            userMap?['membership_plan']?['id'] ??
            profileMap?['membership_plan']?['id'] ??
            AccessControlService.membershipPlanId)
        ?.toString()
        .trim();

    if (livePlanId != null && livePlanId.isNotEmpty && livePlanId != 'null') {
      if (plan.id == livePlanId || plan.code == livePlanId) return true;
    }

    final liveSlug = (userMap?['membership_plan']?['slug'] ??
            userMap?['plan_slug'] ??
            profileMap?['plan_slug'] ??
            userMap?['plan_code'] ??
            profileMap?['plan_code'] ??
            userMap?['membership_plan_code'] ??
            profileMap?['membership_plan_code'] ??
            userMap?['zoho_plan_code'] ??
            profileMap?['zoho_plan_code'] ??
            AccessControlService.zohoPlanCode)
        ?.toString()
        .toLowerCase()
        .trim();

    if (liveSlug != null && liveSlug.isNotEmpty && liveSlug != 'null') {
      if (pSlug == liveSlug || pCode == liveSlug) return true;
    }

    return false;
  }

  Widget _buildUpgradePlansTab({
    required List<SubscriptionPlan> plans,
    required SubscriptionPlan? activePlan,
    required SubscriptionHistory? activeSubscription,
    required Map<String, dynamic>? profileMap,
    required bool isLoading,
  }) {
    if (isLoading && plans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final bool isFampreneur = AppEnvironment.product == Product.fampreneur;

    return RefreshIndicator(
      onRefresh: () async {
        SubscriptionBloc.clearCache();
        await AccessControlService.refreshFromServerIfPossible();
        await MembersCacheService.instance.getCurrentUserProfile(forceRefresh: true);
        if (mounted) {
          setState(() {});
          context.read<SubscriptionBloc>().add(const FetchSubscriptionPlansEvent());
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isPostApproval) _buildPostApprovalHeader(),
              if (!widget.isPostApproval && _isUserInFreeTrial(profileMap) && activeSubscription == null)
                _buildTrialActiveBanner(),
              const SizedBox(height: 8),
              const PremiumFeaturesList(),
              const SizedBox(height: 14),

              // Plans List
              ...plans.map((plan) {
                final bool isPlanActive = _checkIfPlanIsActive(
                  plan: plan,
                  activePlan: activePlan,
                  profileMap: profileMap,
                );

                return PostpaidPlanCard(
                  plan: plan,
                  isActive: isPlanActive,
                  onPayTap: () {
                    _selectedPlanCodeNotifier.value = plan.code;
                    if (isFampreneur) {
                      context.read<SubscriptionBloc>().add(
                        CreatePaymentOrderEvent(
                          plan.id.isNotEmpty ? plan.id : plan.code,
                        ),
                      );
                    } else {
                      context.read<SubscriptionBloc>().add(
                        StartCheckoutEvent(plan.code),
                      );
                    }
                  },
                );
              }),
              if (widget.isPostApproval) _buildPostApprovalTrialSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }



  List<SubscriptionPlan> _getPlansFromState(SubscriptionState state) {
    List<SubscriptionPlan> plans = const [];
    if (state is SubscriptionPlansLoaded) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutLoading) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutSuccess) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutError) {
      plans = state.plans;
    } else if (state is PaymentOrderCreatedState) {
      plans = state.plans;
    } else if (state is PaymentVerifyingState) {
      plans = state.plans;
    } else if (state is PaymentSuccessState) {
      plans = state.plans;
    } else if (state is PaymentFailureState) {
      plans = state.plans;
    }
    if (widget.hideMonthlyPlans) {
      plans = plans.where((plan) {
        final nameLower = '${plan.code} ${plan.name} ${plan.description}'
            .toLowerCase();
        return !nameLower.contains('1 month') &&
            !nameLower.contains('1-month') &&
            !nameLower.contains('1month') &&
            !nameLower.contains('monthly');
      }).toList();
    }

    final ordered = List<SubscriptionPlan>.from(plans);
    ordered.sort((a, b) {
      // 1. Free / lifetime plans first
      if (a.isFree != b.isFree) return a.isFree ? -1 : 1;

      // 2. Explicit sortOrder if configured and distinct (> 0)
      if (a.sortOrder != b.sortOrder && a.sortOrder > 0 && b.sortOrder > 0) {
        return a.sortOrder.compareTo(b.sortOrder);
      }

      // 3. Ascending order of duration: 1 Year (12m) -> 2 Years (24m) -> 5 Years (60m)
      final aMonths = a.durationMonths > 0
          ? a.durationMonths
          : (a.durationDays > 0 ? (a.durationDays / 30).round() : 0);
      final bMonths = b.durationMonths > 0
          ? b.durationMonths
          : (b.durationDays > 0 ? (b.durationDays / 30).round() : 0);
      if (aMonths != bMonths) return aMonths.compareTo(bMonths);

      // 4. Secondary sort by price
      return a.price.compareTo(b.price);
    });

    return ordered;
  }

  String? _getMiddlePlanCode(List<SubscriptionPlan> plans) {
    if (plans.isEmpty) return null;
    for (final plan in plans) {
      if (plan.name.toLowerCase().contains('month') ||
          plan.name.toLowerCase().contains('monthly')) {
        return plan.code;
      }
    }
    // In sorted list (1 Year, 2 Years, 5 Years), pick middle one (2 Years)
    if (plans.length >= 3) {
      return plans[1].code;
    }
    return plans.isNotEmpty ? plans[0].code : null;
  }
}
