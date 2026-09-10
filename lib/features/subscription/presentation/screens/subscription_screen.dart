// ignore_for_file: use_null_aware_elements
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedPlanCodeNotifier = ValueNotifier<String?>(null);
    _refreshProfileData();
  }

  Future<void> _refreshProfileData() async {
    await AccessControlService.refreshFromServerIfPossible();
    await MembersCacheService.instance.getCurrentUserProfile(forceRefresh: true);
    if (mounted) {
      setState(() {});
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
                  MembersCacheService.instance.currentUserProfile;

              final activeSubscription = _findActiveHistory(history);
              final activePlan = _resolveActivePlan(
                plans: plans,
                activeSub: activeSubscription,
                profileMap: profileMap,
              );

              if (plans.isNotEmpty && _selectedPlanCodeNotifier.value == null) {
                if (activePlan != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _selectedPlanCodeNotifier.value = activePlan.code;
                  });
                } else {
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
                MembersCacheService.instance.currentUserProfile;

            // Resolve active subscription and active plan
            final activeSubscription = _findActiveHistory(history);
            final activePlan = _resolveActivePlan(
              plans: plans,
              activeSub: activeSubscription,
              profileMap: profileMap,
            );

            if (plans.isNotEmpty && _selectedPlanCodeNotifier.value == null) {
              if (activePlan != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _selectedPlanCodeNotifier.value = activePlan.code;
                });
              } else {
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
      final s = h.status.toLowerCase();
      final p = h.paymentStatus.toLowerCase();
      final isPaid = s == 'active' || s == 'paid' || p == 'success' || p == 'paid';
      if (!isPaid) return false;
      if (h.endsAt != null && h.endsAt!.isBefore(DateTime.now())) {
        return false;
      }
      return true;
    }).toList();

    return activeList.isNotEmpty ? activeList.first : null;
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

    // 1. Check if user is Free
    if (AccessControlService.isFreePeer) {
      for (final p in plans) {
        if (p.isFree || p.price == 0 || p.name.toLowerCase().contains('free') || p.name.toLowerCase().contains('lifetime')) {
          return p;
        }
      }
      return null;
    }

    // 2. Extract live profile membership data (Source of Truth for Admin Panel changes)
    DateTime? liveEndsAt = AccessControlService.membershipEndsAt;
    DateTime? liveStartsAt = AccessControlService.membershipStartsAt;
    String? livePlanId;
    String? livePlanCode;
    String? livePlanSlug;
    String? livePlanName;

    if (profileMap != null) {
      liveEndsAt ??= membershipDateFromProfileMap(profileMap, isEnd: true);
      liveStartsAt ??= membershipDateFromProfileMap(profileMap, isEnd: false);

      livePlanId = (profileMap['membership_plan_id'] ??
              profileMap['plan_id'] ??
              profileMap['current_plan_id'] ??
              profileMap['membership_plan']?['id'])
          ?.toString();

      livePlanCode = (profileMap['plan_code'] ??
              profileMap['current_plan_code'] ??
              profileMap['membership_plan']?['plan_code'] ??
              profileMap['membership_plan']?['code'])
          ?.toString();

      livePlanSlug = (profileMap['slug'] ??
              profileMap['plan_slug'] ??
              profileMap['membership_plan']?['slug'])
          ?.toString();

      livePlanName = (profileMap['membership_plan_name'] ??
              profileMap['plan_name'] ??
              profileMap['membership_plan']?['name'] ??
              profileMap['membership_status_label'])
          ?.toString();
    }

    // 2a. Match by live profile explicit plan ID, Code, Slug, or Name
    if (livePlanId != null && livePlanId.isNotEmpty) {
      for (final p in plans) {
        if (p.id.isNotEmpty && p.id == livePlanId) return p;
      }
    }
    if (livePlanCode != null && livePlanCode.isNotEmpty) {
      for (final p in plans) {
        if (p.code.isNotEmpty && p.code == livePlanCode) return p;
      }
    }
    if (livePlanSlug != null && livePlanSlug.isNotEmpty) {
      for (final p in plans) {
        if (p.slug.isNotEmpty && p.slug == livePlanSlug) return p;
      }
    }
    if (livePlanName != null && livePlanName.trim().isNotEmpty) {
      final normName = livePlanName.trim().toLowerCase();
      for (final p in plans) {
        if (p.name.trim().toLowerCase() == normName) return p;
      }
    }

    // 2b. Match by live profile dates (Admin panel updates change membership_ends_at)
    if (liveEndsAt != null) {
      final now = DateTime.now();
      final remainingDays = liveEndsAt.difference(now).inDays;
      final totalDays = liveStartsAt != null
          ? liveEndsAt.difference(liveStartsAt).inDays
          : remainingDays;

      if (totalDays >= 500 || remainingDays > 400) {
        for (final p in plans) {
          if (p.durationMonths >= 24 || p.name.toLowerCase().contains('2 year')) return p;
        }
      } else if (totalDays >= 60 || remainingDays > 35) {
        // User has 1-Year (or > 1 month) active duration!
        for (final p in plans) {
          if ((p.durationMonths >= 12 && p.durationMonths < 24) ||
              p.name.toLowerCase().contains('1 year') ||
              p.name.toLowerCase().contains('annual') ||
              p.name.toLowerCase().contains('yearly')) {
            return p;
          }
        }
      } else if (totalDays > 0 || (remainingDays <= 35 && remainingDays >= -30)) {
        // User has 1-Month duration!
        for (final p in plans) {
          if (p.durationMonths == 1 ||
              p.name.toLowerCase().contains('1 month') ||
              p.name.toLowerCase().contains('monthly') ||
              p.code.toLowerCase().contains('month')) {
            return p;
          }
        }
      }
    }

    // 2c. Match by membership_status string keyword
    final statusLabel = (AccessControlService.membershipStatus ?? '').toLowerCase();
    if (statusLabel.contains('2 year') || statusLabel.contains('24')) {
      for (final p in plans) {
        if (p.durationMonths >= 24 || p.name.toLowerCase().contains('2 year')) return p;
      }
    }
    if (statusLabel.contains('1 year') || statusLabel.contains('12') || statusLabel.contains('annual')) {
      for (final p in plans) {
        if (p.durationMonths == 12 || p.name.toLowerCase().contains('1 year') || p.name.toLowerCase().contains('annual')) return p;
      }
    }
    if (statusLabel.contains('1 month') || statusLabel.contains('monthly') || statusLabel.contains('30')) {
      for (final p in plans) {
        if (p.durationMonths == 1 || p.name.toLowerCase().contains('month') || p.code.toLowerCase().contains('month')) return p;
      }
    }

    // 3. Match from active subscription history entry (as fallback if profile dates not found)
    if (activeSub != null) {
      for (final p in plans) {
        if (p.id.isNotEmpty && activeSub.planId != null && activeSub.planId!.isNotEmpty && p.id == activeSub.planId) {
          return p;
        }
        if (p.code.isNotEmpty && activeSub.planCode != null && activeSub.planCode!.isNotEmpty && p.code == activeSub.planCode) {
          return p;
        }
        if (p.slug.isNotEmpty && activeSub.planSlug != null && activeSub.planSlug!.isNotEmpty && p.slug == activeSub.planSlug) {
          return p;
        }
      }

      final subName = activeSub.planName.toLowerCase().trim();
      if (subName.isNotEmpty && subName != 'membership plan' && subName != 'fempreneur membership') {
        for (final p in plans) {
          final pName = p.name.toLowerCase().trim();
          if (pName == subName) return p;
          if (pName.contains(subName) || subName.contains(pName)) return p;
        }
      }

      if (activeSub.startsAt != null && activeSub.endsAt != null) {
        final days = activeSub.endsAt!.difference(activeSub.startsAt!).inDays;
        if (days >= 500) {
          for (final p in plans) {
            if (p.durationMonths >= 24 || p.name.toLowerCase().contains('2 year')) return p;
          }
        } else if (days >= 60) {
          for (final p in plans) {
            if ((p.durationMonths >= 12 && p.durationMonths < 24) ||
                p.name.toLowerCase().contains('1 year') ||
                p.name.toLowerCase().contains('annual')) {
              return p;
            }
          }
        } else if (days > 0) {
          for (final p in plans) {
            if (p.durationMonths == 1 || p.name.toLowerCase().contains('month') || p.code.toLowerCase().contains('month')) {
              return p;
            }
          }
        }
      }
    }

    // 4. Default Pro to 1 Year plan if verified active subscription or future end date exists
    if (AccessControlService.isPro && (activeSub != null || AccessControlService.membershipEndsAt != null)) {
      for (final p in plans) {
        if (p.durationMonths == 12 || p.name.toLowerCase().contains('1 year') || p.name.toLowerCase().contains('annual')) {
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
              const SizedBox(height: 8),
              const PremiumFeaturesList(),
              const SizedBox(height: 14),

              // Plans List
              ...plans.map((plan) {
                final bool isPlanActive = !widget.isPostApproval && activePlan != null &&
                    ((plan.id.isNotEmpty && activePlan.id.isNotEmpty && plan.id == activePlan.id) ||
                     (plan.code.isNotEmpty && activePlan.code.isNotEmpty && plan.code == activePlan.code) ||
                     (plan.slug.isNotEmpty && activePlan.slug.isNotEmpty && plan.slug == activePlan.slug) ||
                     (plan.name.trim().isNotEmpty && plan.name.toLowerCase().trim() == activePlan.name.toLowerCase().trim()));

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
    return List<SubscriptionPlan>.from(plans);
  }

  String? _getMiddlePlanCode(List<SubscriptionPlan> plans) {
    for (final plan in plans) {
      if (plan.name.toLowerCase().contains('month') ||
          plan.name.toLowerCase().contains('monthly')) {
        return plan.code;
      }
    }
    return plans.isNotEmpty ? plans[0].code : null;
  }
}
