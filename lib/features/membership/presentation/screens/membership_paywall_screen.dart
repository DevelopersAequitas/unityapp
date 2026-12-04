import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/gst_prompt_sheet.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/autopay_entities.dart';
import '../../domain/entities/membership_payment_order_entity.dart';
import '../../domain/entities/membership_plan_entity.dart';
import '../../domain/usecases/create_membership_payment_order_usecase.dart';
import '../../domain/usecases/get_membership_plans_usecase.dart';
import '../../domain/usecases/get_subscription_history_usecase.dart';
import '../../domain/usecases/initiate_plan_checkout_usecase.dart';
import '../../domain/usecases/verify_checkout_status_usecase.dart';
import '../../domain/usecases/verify_membership_payment_usecase.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/autopay_state.dart';
import '../bloc/membership_bloc.dart';
import '../bloc/membership_event.dart';
import '../bloc/membership_state.dart';
import '../widgets/autopay_membership_section.dart';
import '../widgets/paywall/paywall_features_grid.dart';
import '../widgets/paywall/paywall_footer_skyline.dart';
import '../widgets/paywall/paywall_hero_section.dart';

class MembershipPaywallScreen extends StatelessWidget {
  const MembershipPaywallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => MembershipBloc(
        getMembershipPlansUseCase: ctx.read<GetMembershipPlansUseCase>(),
        createMembershipPaymentOrderUseCase: ctx
            .read<CreateMembershipPaymentOrderUseCase>(),
        verifyMembershipPaymentUseCase: ctx
            .read<VerifyMembershipPaymentUseCase>(),
        initiatePlanCheckoutUseCase: ctx.read<InitiatePlanCheckoutUseCase>(),
        verifyCheckoutStatusUseCase: ctx.read<VerifyCheckoutStatusUseCase>(),
        getSubscriptionHistoryUseCase: ctx
            .read<GetSubscriptionHistoryUseCase>(),
      )..add(const MembershipPlansFetchRequested()),
      child: const _PaywallView(),
    );
  }
}

class _PaywallView extends StatefulWidget {
  const _PaywallView();

  @override
  State<_PaywallView> createState() => _PaywallViewState();
}

class _PaywallViewState extends State<_PaywallView>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _plansScrollController = ScrollController();
  int _selectedPageIndex = 1;
  bool _hasInitializedPage = false;
  String? _activeHostedPageId;
  String? _openedPaymentOrderId;
  String? _openedAutoPaySessionId;
  bool _isWaitingForPayment = false;

  void _openAutoPayRazorpayCheckout(AutoPayCheckoutSessionEntity session) {
    if (_openedAutoPaySessionId == session.razorpaySubscriptionId) return;
    _openedAutoPaySessionId = session.razorpaySubscriptionId;

    RazorpayService.instance.openSubscriptionCheckout(
      key: session.razorpayKeyId,
      subscriptionId: session.razorpaySubscriptionId,
      name: 'Peers Global Unity',
      description:
          '${session.planName}: ${session.recurringAmountText} ${session.frequencyText}',
      allowedMethods: session.allowedMethods,
      prefillName: session.prefillName,
      prefillEmail: session.prefillEmail,
      prefillContact: session.prefillContact,
      onSuccess: (response) {
        _openedAutoPaySessionId = null;
        if (!mounted) return;
        context.read<AutoPayBloc>().add(
              AutoPayCheckoutSucceeded(
                subscriptionId: session.subscriptionId,
                razorpayPaymentId: response.paymentId ?? '',
                razorpaySubscriptionId: session.razorpaySubscriptionId,
                razorpaySignature: response.signature ?? '',
              ),
            );
      },
      onError: (response) {
        _openedAutoPaySessionId = null;
        if (!mounted) return;
        context.read<AutoPayBloc>().add(
              AutoPayCheckoutFailed(
                subscriptionId: session.subscriptionId,
                errorCode: response.code,
                errorMessage: response.message,
              ),
            );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context.read<AutoPayBloc>().add(const AutoPayLoadRequested());
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _plansScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      try {
        context.read<AutoPayBloc>().add(
              const AutoPayLoadRequested(silent: true),
            );
      } catch (_) {}
      if (_isWaitingForPayment && _activeHostedPageId != null) {
        context.read<MembershipBloc>().add(
          MembershipCheckoutStatusVerified(_activeHostedPageId!),
        );
      }
    }
  }

  void _openRazorpayCheckout(
    MembershipPaymentOrderEntity order,
    MembershipPlanEntity? selectedPlan,
  ) {
    if (_openedPaymentOrderId == order.orderId) {
      return;
    }
    _openedPaymentOrderId = order.orderId;

    final profile = context.read<ProfileBloc>().state.profile;
    RazorpayService.instance.openCheckout(
      key: order.keyId,
      amount: order.amount,
      name: order.name ?? 'Peers Unity',
      description: order.description ?? selectedPlan?.name ?? 'Pro Membership',
      orderId: order.orderId,
      prefillName: profile?.displayName ?? order.prefillName,
      prefillEmail: profile?.email ?? order.prefillEmail,
      prefillContact: profile?.phone ?? order.prefillContact,
      onSuccess: (response) {
        if (!mounted) return;
        context.read<MembershipBloc>().add(
          MembershipVerifyPaymentRequested(
            orderId: response.orderId ?? order.orderId,
            paymentId: response.paymentId ?? '',
            signature: response.signature ?? '',
            gstNumber: order.gstNumber,
          ),
        );
      },
      onError: (response) {
        if (!mounted) return;
        _openedPaymentOrderId = null;
        AppSnackBar.showError(
          context,
          response.message ?? 'Payment cancelled or failed. Please try again.',
        );
      },
    );
  }

  Future<void> _handleCheckout(String checkoutUrl, String hostedPageId) async {
    if (!OfflineGuard.check(context, actionName: 'open membership checkout')) {
      return;
    }
    _activeHostedPageId = hostedPageId;
    _isWaitingForPayment = true;
    try {
      final uri = Uri.parse(checkoutUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(uri);
      }
    } catch (e) {
      _isWaitingForPayment = false;
    }
  }

  AutoPayPlanEntity? _findMatchingAutoPayPlan(
    AutoPayState autoPayState,
    String planId,
  ) {
    if (!autoPayState.enabled || autoPayState.blocked != null) return null;
    final sub = autoPayState.currentSubscription;
    final canStart = sub == null || sub.isEnded;
    if (!canStart) return null;
    for (final p in autoPayState.plans) {
      if (p.membershipPlanId == planId) return p;
    }
    return null;
  }

  void _startOneTimeCheckout(MembershipPlanEntity plan) {
    GstPromptSheet.ensureGstNumber(
      context,
      onProceed: (effectiveGst) {
        if (!context.mounted) return;
        context.read<MembershipBloc>().add(
          MembershipCreatePaymentOrderRequested(
            membershipPlanId: plan.id,
            gstNumber: effectiveGst,
          ),
        );
      },
    );
  }

  Future<void> _handleChoosePlan(MembershipPlanEntity plan) async {
    HapticFeedback.mediumImpact();
    if (!OfflineGuard.check(
      context,
      actionName: 'upgrade or renew membership',
    )) {
      return;
    }

    AutoPayPlanEntity? matchingAutoPay;
    try {
      matchingAutoPay = _findMatchingAutoPayPlan(
        context.read<AutoPayBloc>().state,
        plan.id,
      );
    } catch (_) {}

    if (matchingAutoPay != null) {
      context.read<AutoPayBloc>().add(AutoPayDirectCheckoutRequested(plan.id));
      return;
    }

    _startOneTimeCheckout(plan);
  }

  List<MembershipPlanEntity> _sortPlans(List<MembershipPlanEntity> plans) {
    if (plans.isEmpty) return [];
    final list = List<MembershipPlanEntity>.from(plans);
    list.sort((a, b) {
      if (a.sortOrder != 0 && b.sortOrder != 0 && a.sortOrder != b.sortOrder) {
        return a.sortOrder.compareTo(b.sortOrder);
      }
      if (a.effectiveMonths != b.effectiveMonths) {
        return a.effectiveMonths.compareTo(b.effectiveMonths);
      }
      return a.price.compareTo(b.price);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profile = context.watch<ProfileBloc>().state.profile;
    final userPlanCode = profile?.zohoPlanCode;
    final isPro = profile?.isPro ?? false;

    return Scaffold(
      backgroundColor: isDark ? AppColor.darkBackground : AppColor.white,
      appBar: AppCommonBar(
        title: 'Peers Pro Membership',
        showBack: true,
        showSearch: false,
        showNotifications: false,
        showProfile: false,
        onBackTap: () => Navigator.of(context).pop(),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, size: 21),
            tooltip: 'Help & Support',
            onPressed: () => Navigator.of(context).pushNamed(
              AppRoutes.submitTicket,
              arguments: {
                'screen_name': 'Membership Paywall',
                'department': 'Billing & Membership',
                'subject': 'Help with Pro Membership',
              },
            ),
          ),
        ],
      ),
      body: BlocListener<AutoPayBloc, AutoPayState>(
        listener: (context, autoPayState) {
          if (autoPayState.checkoutSession != null) {
            _openAutoPayRazorpayCheckout(autoPayState.checkoutSession!);
          }
          if (autoPayState.justUpdatedSubscription) {
            try {
              context.read<ProfileBloc>().add(const ProfileRefreshRequested());
            } catch (_) {}
          }
          if (autoPayState.errorMessage != null &&
              autoPayState.errorMessage!.isNotEmpty) {
            AppSnackBar.showError(context, autoPayState.errorMessage!);
          }
        },
        child: BlocConsumer<MembershipBloc, MembershipState>(
        listener: (context, state) {
          if (state.status == MembershipStatus.orderReady &&
              state.paymentOrder != null) {
            _openRazorpayCheckout(state.paymentOrder!, state.selectedPlan);
          } else if (state.status == MembershipStatus.checkoutReady &&
              state.checkoutSession != null) {
            _handleCheckout(
              state.checkoutSession!.checkoutUrl,
              state.checkoutSession!.hostedPageId,
            );
          } else if (state.status == MembershipStatus.verificationSuccess) {
            _isWaitingForPayment = false;
            _activeHostedPageId = null;
            AppSnackBar.showSuccess(
              context,
              '🎉 Membership payment confirmed! Welcome to Peers Pro.',
            );

            // 1. Instant real-time local update to ProfileBloc so UI updates without any delay
            final currentProfile = context.read<ProfileBloc>().state.profile;
            if (currentProfile != null) {
              final subStatus = state.subscriptionStatus;
              final planCode =
                  subStatus?.zohoPlanCode ??
                  state.selectedPlan?.planCode ??
                  currentProfile.zohoPlanCode ??
                  '012';
              final updated = currentProfile.copyWith(
                isPro: true,
                membershipStatus:
                    (subStatus?.membershipStatus != null &&
                        subStatus!.membershipStatus.isNotEmpty)
                    ? subStatus.membershipStatus
                    : 'Only Unity Peer',
                membershipStatusLabel:
                    (subStatus?.membershipStatus != null &&
                        subStatus!.membershipStatus.isNotEmpty)
                    ? subStatus.membershipStatus
                    : 'Only Unity Peer',
                membershipStartsAt:
                    subStatus?.membershipStartsAt?.toIso8601String() ??
                    currentProfile.membershipStartsAt,
                membershipEndsAt:
                    subStatus?.membershipEndsAt?.toIso8601String() ??
                    currentProfile.membershipEndsAt,
                zohoPlanCode: planCode,
                zohoSubscriptionId:
                    subStatus?.zohoSubscriptionId ??
                    currentProfile.zohoSubscriptionId,
              );
              context.read<ProfileBloc>().add(ProfileLocallyUpdated(updated));
            }

            // 2. Force network refresh to fetch and cache the authoritative updated profile from backend
            context.read<ProfileBloc>().add(
              const ProfileFetchRequested(forceRefresh: true),
            );
            context.read<MembershipBloc>().add(
              const MembershipPlansFetchRequested(),
            );
          } else if (state.status == MembershipStatus.verificationFailed) {
            _isWaitingForPayment = false;
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              AppSnackBar.showError(context, state.errorMessage!);
            }
          } else if (state.status == MembershipStatus.error) {
            _isWaitingForPayment = false;
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              AppSnackBar.showError(context, state.errorMessage!);
            }
          }
        },
        builder: (context, state) {
          final rawPlans = state.plans;
          final plans = _sortPlans(rawPlans);
          final isLoading =
              (state.status == MembershipStatus.initial ||
                  state.status == MembershipStatus.loading) &&
              plans.isEmpty;
          final isCreatingOrder =
              state.status == MembershipStatus.creatingOrder;
          final isCheckoutLoading =
              state.status == MembershipStatus.checkoutLoading ||
              isCreatingOrder;
          final isVerifying = state.status == MembershipStatus.verifying;

          // Automatically focus popular/annual plan on initial load
          if (!_hasInitializedPage && plans.isNotEmpty) {
            final annualIndex = plans.indexWhere(
              (p) =>
                  p.isPopular ||
                  p.effectiveMonths == 12 ||
                  p.planCode == '013' ||
                  (p.name.toLowerCase().contains('year') &&
                      !p.name.toLowerCase().contains('2')),
            );
            final targetIdx = annualIndex != -1
                ? annualIndex
                : (plans.length > 1 ? 1 : 0);
            _hasInitializedPage = true;
            _selectedPageIndex = targetIdx;
          }

          if (isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColor.primaryBlue,
              ),
            );
          }

          if (state.status == MembershipStatus.error && plans.isEmpty) {
            return AppErrorView(
              screenName: 'Membership Paywall',
              message: state.errorMessage,
              onRetry: () => context.read<MembershipBloc>().add(
                const MembershipPlansFetchRequested(),
              ),
            );
          }

          return Container(
            color: isDark ? AppColor.darkBackground : AppColor.white,
            child: SafeArea(
              top: false,
              bottom: false,
              child: ResponsiveContainer(
                child: Stack(
                  children: [
                    CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const PaywallHeroSection(),
                              const SizedBox(height: 4),
                              const PaywallFeaturesGrid(),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: AutoPayMembershipSection(
                                  existingPlanIds: plans
                                      .map((p) => p.id)
                                      .toSet(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              BlocBuilder<AutoPayBloc, AutoPayState>(
                                builder: (context, autoPayState) {
                                  final elig =
                                      autoPayState.manualRenewalEligibility;
                                  if (!autoPayState.isManualPayAllowed &&
                                      elig != null) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: AppColor.lightSurface,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColor.lightBorder,
                                          ),
                                        ),
                                        child: Text(
                                          elig.message ??
                                              'AutoPay is on. Cancel it before paying manually.',
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                            color: AppColor.lightTextSecondary,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildChoosePlanHeader(plans, isDark),
                                      const SizedBox(height: 10),
                                      _buildSideBySidePlansRow(
                                        context,
                                        plans,
                                        _selectedPageIndex,
                                        userPlanCode,
                                        isPro,
                                        isCreatingOrder: isCreatingOrder,
                                        isDark: isDark,
                                      ),
                                      if (autoPayState.enabled &&
                                          autoPayState.plans.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            10,
                                            16,
                                            0,
                                          ),
                                          child: Text(
                                            'By continuing with AutoPay, you agree to our AutoPay policy. Automatic payments continue each billing period until cancelled.',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                              color: isDark
                                                  ? AppColor.darkTextSecondary
                                                  : AppColor.lightTextSecondary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: PaywallFooterSkyline(),
                          ),
                        ),
                      ],
                    ),
                    if (isCheckoutLoading || isVerifying)
                      _buildVerifyingOverlay(
                        context,
                        isCheckoutLoading: isCheckoutLoading,
                        isDark: isDark,
                      ),
                    BlocBuilder<AutoPayBloc, AutoPayState>(
                      builder: (context, autoPayState) {
                        if (autoPayState.status == AutoPayStatus.busy ||
                            autoPayState.isVerifying) {
                          return _buildVerifyingOverlay(
                            context,
                            isCheckoutLoading: !autoPayState.isVerifying,
                            isDark: isDark,
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildChoosePlanHeader(List<MembershipPlanEntity> plans, bool isDark) {
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Choose Your Plan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textPri,
            ),
          ),
          if (plans.length > 3)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swipe_rounded, size: 13, color: Color(0xFF6366F1)),
                  SizedBox(width: 4),
                  Text(
                    'Swipe for more',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSideBySidePlansRow(
    BuildContext context,
    List<MembershipPlanEntity> sortedPlans,
    int selectedIndex,
    String? userPlanCode,
    bool isPro, {
    required bool isCreatingOrder,
    required bool isDark,
  }) {
    if (sortedPlans.isEmpty) return const SizedBox.shrink();

    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final contentWidth = availableWidth - 24;

        // Dynamic responsiveness:
        // When contentWidth allows >= 105px per card, all plans fit side-by-side evenly.
        // If there are more plans (4, 5+) or screen width is narrow (< 105px per card),
        // it seamlessly switches to horizontal scroll with 115-130px cards and peek,
        // guaranteeing ZERO RenderFlex overflow on ANY screen size (from 320px to 1000px+).
        final bool shouldScroll =
            sortedPlans.length > 1 && (contentWidth / sortedPlans.length) < 105;

        if (!shouldScroll) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(sortedPlans.length, (index) {
                  final plan = sortedPlans[index];
                  final isSelected = selectedIndex == index;
                  final isAnnual =
                      plan.isPopular ||
                      plan.effectiveMonths == 12 ||
                      plan.planCode == '013' ||
                      (plan.name.toLowerCase().contains('year') &&
                          !plan.name.toLowerCase().contains('2'));
                  final isCurrentPlan =
                      isPro &&
                      (userPlanCode == plan.planCode ||
                          userPlanCode == plan.id ||
                          (userPlanCode == null && plan.planCode == '012'));

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: index == 0 ? 0 : 4,
                        right: index == sortedPlans.length - 1 ? 0 : 4,
                      ),
                      child: _buildPlanCardItem(
                        context,
                        plan: plan,
                        index: index,
                        isSelected: isSelected,
                        isCurrentPlan: isCurrentPlan,
                        isAnnual: isAnnual,
                        isDark: isDark,
                        isCreatingOrder: isCreatingOrder,
                        textPri: textPri,
                        textSec: textSec,
                      ),
                    ),
                  );
                }),
              ),
            ),
          );
        } else {
          // Smooth side-by-side row with optimal card width and peek
          final cardWidth = (contentWidth / 2.7).clamp(115.0, 130.0);

          return SingleChildScrollView(
            controller: _plansScrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(sortedPlans.length, (index) {
                  final plan = sortedPlans[index];
                  final isSelected = selectedIndex == index;
                  final isAnnual =
                      plan.isPopular ||
                      plan.effectiveMonths == 12 ||
                      plan.planCode == '013' ||
                      (plan.name.toLowerCase().contains('year') &&
                          !plan.name.toLowerCase().contains('2'));
                  final isCurrentPlan =
                      isPro &&
                      (userPlanCode == plan.planCode ||
                          userPlanCode == plan.id ||
                          (userPlanCode == null && plan.planCode == '012'));

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == sortedPlans.length - 1 ? 0 : 8,
                    ),
                    child: SizedBox(
                      width: cardWidth,
                      child: _buildPlanCardItem(
                        context,
                        plan: plan,
                        index: index,
                        isSelected: isSelected,
                        isCurrentPlan: isCurrentPlan,
                        isAnnual: isAnnual,
                        isDark: isDark,
                        isCreatingOrder: isCreatingOrder,
                        textPri: textPri,
                        textSec: textSec,
                      ),
                    ),
                  );
                }),
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildPlanCardItem(
    BuildContext context, {
    required MembershipPlanEntity plan,
    required int index,
    required bool isSelected,
    required bool isCurrentPlan,
    required bool isAnnual,
    required bool isDark,
    required bool isCreatingOrder,
    required Color textPri,
    required Color textSec,
  }) {
    final cardBg = isDark ? AppColor.darkSurface : Colors.white;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedPageIndex = index);
        context.read<MembershipBloc>().add(MembershipPlanSelected(plan));
        if (_plansScrollController.hasClients) {
          final targetOffset = (index * 130.0 - 40.0).clamp(
            0.0,
            _plansScrollController.position.maxScrollExtent,
          );
          _plansScrollController.animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          // 2-stop gradient border for selected card
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0xFF6366F1).withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: isSelected ? 14 : 4,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: EdgeInsets.all(isSelected ? 1.8 : 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(isSelected ? 14.2 : 16),
            border: isSelected
                ? null
                : Border.all(
                    color: isDark
                        ? AppColor.darkBorder
                        : const Color(0xFFE2E8F0),
                    width: 1.0,
                  ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Plan Title directly from backend (No extra 'Pro' added)
              Text(
                plan.name.trim(),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? const Color(0xFF4F46E5)
                      : (isDark
                            ? const Color(0xFFE2E8F0)
                            : const Color(0xFF334155)),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 5),

              // 2. Micro-pill badge (Current / ✦ Most Popular)
              SizedBox(
                height: 18,
                child: isCurrentPlan
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(
                                0xFF10B981,
                              ).withValues(alpha: 0.3),
                              width: 0.6,
                            ),
                          ),
                          child: const Text(
                            'Current Plan',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      )
                    : (isAnnual
                          ? Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                // decoration: BoxDecoration(
                                //   color: isDark
                                //       ? const Color(
                                //           0xFF6366F1,
                                //         ).withValues(alpha: 0.2)
                                //       : const Color(0xFFEEF2FF),
                                //   borderRadius: BorderRadius.circular(10),
                                //   border: Border.all(
                                //     color: const Color(
                                //       0xFF6366F1,
                                //     ).withValues(alpha: isDark ? 0.45 : 0.25),
                                //     width: 0.6,
                                //   ),
                                // ),
                                // child: const Text(
                                //   '✦ Most Popular',
                                //   style: TextStyle(
                                //     fontSize: 8.5,
                                //     fontWeight: FontWeight.w700,
                                //     color: Color(0xFF4F46E5),
                                //     letterSpacing: 0.2,
                                //   ),
                                // ),
                              ),
                            )
                          : Builder(
                              builder: (context) {
                                AutoPayPlanEntity? matchingAutoPay;
                                try {
                                  matchingAutoPay = _findMatchingAutoPayPlan(
                                    context.watch<AutoPayBloc>().state,
                                    plan.id,
                                  );
                                } catch (_) {}
                                if (matchingAutoPay == null) {
                                  return const SizedBox.shrink();
                                }
                                return Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColor.primaryBlue.withValues(
                                        alpha: isDark ? 0.2 : 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'AutoPay',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColor.primaryBlue,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )),
              ),
              const SizedBox(height: 8),

              // 3. Balanced Monthly Price (Full size ₹ + Amount together)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      plan.formattedMonthlyPrice,
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? const Color(0xFF4F46E5)
                            : (isDark
                                  ? const Color(0xFFE2E8F0)
                                  : const Color(0xFF334155)),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '/month',
                      style: TextStyle(
                        fontSize: 10.0,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Embedded Choose plan button with rich gradient for selected
              SizedBox(
                width: double.infinity,
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isSelected
                        ? null
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFF8FAFC)),
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? null
                        : Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                            width: 0.8,
                          ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(
                                0xFF6366F1,
                              ).withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: ElevatedButton(
                    onPressed: isCreatingOrder
                        ? null
                        : () => _handleChoosePlan(plan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: (isCreatingOrder && isSelected)
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              isCurrentPlan ? 'Current Plan' : 'Choose Plan',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                          ? const Color(0xFFCBD5E1)
                                          : const Color(0xFF475569)),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlanFeaturesChecklist(
    BuildContext context,
    List<MembershipPlanEntity> sortedPlans,
    int selectedIndex, {
    required bool isDark,
  }) {
    if (sortedPlans.isEmpty) return const SizedBox.shrink();
    final plan = selectedIndex < sortedPlans.length
        ? sortedPlans[selectedIndex]
        : sortedPlans.first;

    final cardBg = isDark ? AppColor.darkSurface : Colors.white;
    final borderColor = isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0);
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    final features = plan.resolvedFeatures;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${plan.name.trim()} Features',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPri,
              ),
            ),
            const SizedBox(height: 10),
            Column(
              children: features.map((feature) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textPri,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyingOverlay(
    BuildContext context, {
    required bool isCheckoutLoading,
    required bool isDark,
  }) {
    return Container(
      color: Colors.black.withValues(alpha: 0.55),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: isDark ? AppColor.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.8,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isCheckoutLoading
                    ? 'Preparing Order...'
                    : 'Verifying Payment...',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                  color: isDark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isCheckoutLoading
                    ? 'Securely connecting to Razorpay payment gateway...'
                    : 'Confirming your transaction in real-time. Please wait...',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12,
                  color: isDark
                      ? AppColor.darkTextSecondary
                      : AppColor.lightTextSecondary,
                ),
              ),
              if (!isCheckoutLoading) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    _isWaitingForPayment = false;
                    context.read<MembershipBloc>().add(
                      const MembershipPlansFetchRequested(),
                    );
                  },
                  child: Text(
                    'Cancel / Check Later',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColor.primaryBlue,
                      fontWeight: FontWeight.w500,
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
}
