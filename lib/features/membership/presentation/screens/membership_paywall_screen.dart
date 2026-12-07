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
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';
import '../widgets/autopay_membership_section.dart';
import '../widgets/manage_subscription_section.dart';
import '../widgets/dynamic_offer_card_section.dart';
import '../widgets/paywall/paywall_features_grid.dart';
import '../widgets/paywall/paywall_plans_section.dart';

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
      try {
        context.read<OffersBloc>().add(const OffersLoadRequested());
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
      try {
        context.read<OffersBloc>().add(const OffersLoadRequested(silent: true));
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
        title: 'Peers Pro',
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
      bottomNavigationBar: _buildCheckoutBar(userPlanCode, isPro),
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
              if (state.errorMessage != null &&
                  state.errorMessage!.isNotEmpty) {
                AppSnackBar.showError(context, state.errorMessage!);
              }
            } else if (state.status == MembershipStatus.error) {
              _isWaitingForPayment = false;
              if (state.errorMessage != null &&
                  state.errorMessage!.isNotEmpty) {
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
              final annualIndex = plans.indexWhere(isBestDealPlan);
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
                      LayoutBuilder(
                        builder: (context, constraints) => Align(
                          alignment: Alignment.topCenter,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: constraints.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  BlocBuilder<AutoPayBloc, AutoPayState>(
                                    builder: (context, apState) {
                                      if (hasManageableSubscription(apState)) {
                                        return ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight:
                                                constraints.maxHeight - 4,
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const PaywallFeaturesGrid(),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                    ),
                                                child:
                                                    ManageSubscriptionSection(
                                                      plans: plans,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                      return ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: constraints.maxHeight - 4,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const PaywallFeaturesGrid(),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                                  child:
                                                      DynamicOfferCardSection(),
                                                ),
                                                const SizedBox(height: 12),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 16,
                                                      ),
                                                  child:
                                                      AutoPayMembershipSection(
                                                        existingPlanIds: plans
                                                            .map((p) => p.id)
                                                            .toSet(),
                                                      ),
                                                ),
                                                const SizedBox(height: 16),
                                                BlocBuilder<
                                                  OffersBloc,
                                                  OffersState
                                                >(
                                                  builder: (context, offersState) {
                                                    final hasActiveOffer =
                                                        offersState
                                                                .primaryOffer !=
                                                            null &&
                                                        offersState
                                                            .primaryOffer!
                                                            .isEligible &&
                                                        offersState
                                                                .mySubscription
                                                                ?.hasLiveSubscription !=
                                                            true;
                                                    if (hasActiveOffer) {
                                                      return const SizedBox.shrink();
                                                    }
                                                    return BlocBuilder<
                                                      AutoPayBloc,
                                                      AutoPayState
                                                    >(
                                                      builder: (context, autoPayState) {
                                                        final elig = autoPayState
                                                            .manualRenewalEligibility;
                                                        if (!autoPayState
                                                                .isManualPayAllowed &&
                                                            elig != null) {
                                                          return Padding(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      16,
                                                                ),
                                                            child: Container(
                                                              width: double
                                                                  .infinity,
                                                              padding:
                                                                  const EdgeInsets.all(
                                                                    14,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: AppColor
                                                                    .lightSurface,
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      12,
                                                                    ),
                                                                border: Border.all(
                                                                  color: AppColor
                                                                      .lightBorder,
                                                                ),
                                                              ),
                                                              child: Text(
                                                                elig.message ??
                                                                    'AutoPay is on. Cancel it before paying manually.',
                                                                style: AppTypography
                                                                    .bodyMedium
                                                                    .copyWith(
                                                                      color: AppColor
                                                                          .lightTextSecondary,
                                                                    ),
                                                              ),
                                                            ),
                                                          );
                                                        }
                                                        final autoPayIds = <String>{
                                                          for (final p in plans)
                                                            if (_findMatchingAutoPayPlan(
                                                                  autoPayState,
                                                                  p.id,
                                                                ) !=
                                                                null)
                                                              p.id,
                                                        };
                                                        return PaywallPlansSection(
                                                          plans: plans,
                                                          selectedIndex:
                                                              _selectedPageIndex,
                                                          userPlanCode:
                                                              userPlanCode,
                                                          isPro: isPro,
                                                          autoPayPlanIds:
                                                              autoPayIds,
                                                          onSelect: (i) {
                                                            setState(
                                                              () =>
                                                                  _selectedPageIndex =
                                                                      i,
                                                            );
                                                            context
                                                                .read<
                                                                  MembershipBloc
                                                                >()
                                                                .add(
                                                                  MembershipPlanSelected(
                                                                    plans[i],
                                                                  ),
                                                                );
                                                          },
                                                        );
                                                      },
                                                    );
                                                  },
                                                ),
                                                const SizedBox(height: 16),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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
                      BlocBuilder<OffersBloc, OffersState>(
                        builder: (context, offersState) {
                          if (offersState.status == OffersStatus.busy ||
                              offersState.isConfirmingPayment) {
                            return _buildVerifyingOverlay(
                              context,
                              isCheckoutLoading:
                                  !offersState.isConfirmingPayment,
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

  Widget _buildCheckoutBar(String? userPlanCode, bool isPro) {
    return BlocBuilder<MembershipBloc, MembershipState>(
      builder: (context, state) {
        final plans = _sortPlans(state.plans);
        if (plans.isEmpty) return const SizedBox.shrink();
        return BlocBuilder<OffersBloc, OffersState>(
          builder: (context, offersState) {
            final hasActiveOffer =
                offersState.primaryOffer != null &&
                offersState.primaryOffer!.isEligible &&
                offersState.mySubscription?.hasLiveSubscription != true;
            if (hasActiveOffer) return const SizedBox.shrink();
            return BlocBuilder<AutoPayBloc, AutoPayState>(
              builder: (context, autoPayState) {
                if (hasManageableSubscription(autoPayState)) {
                  return const SizedBox.shrink();
                }
                if (!autoPayState.isManualPayAllowed &&
                    autoPayState.manualRenewalEligibility != null) {
                  return const SizedBox.shrink();
                }
                final plan =
                    plans[_selectedPageIndex.clamp(0, plans.length - 1)];
                final busy =
                    state.status == MembershipStatus.creatingOrder ||
                    state.status == MembershipStatus.checkoutLoading ||
                    state.status == MembershipStatus.verifying;
                return PaywallCheckoutBar(
                  plan: plan,
                  isCurrentPlan: isCurrentUserPlan(
                    plan,
                    isPro: isPro,
                    userPlanCode: userPlanCode,
                  ),
                  isBusy: busy,
                  showAutoPayNote:
                      _findMatchingAutoPayPlan(autoPayState, plan.id) != null,
                  onPressed: () => _handleChoosePlan(plan),
                );
              },
            );
          },
        );
      },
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
