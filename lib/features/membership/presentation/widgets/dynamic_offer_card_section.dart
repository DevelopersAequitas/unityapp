import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/offer_entities.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';

class DynamicOfferCardSection extends StatefulWidget {
  const DynamicOfferCardSection({super.key});

  @override
  State<DynamicOfferCardSection> createState() =>
      _DynamicOfferCardSectionState();
}

class _DynamicOfferCardSectionState extends State<DynamicOfferCardSection> {
  String? _openedRazorpaySubId;

  String _formatAmount(num amount, String currency) {
    final symbol = currency.toUpperCase() == 'INR' ? '₹' : '$currency ';
    if (amount == amount.roundToDouble()) {
      return '$symbol${NumberFormat('#,##0', 'en_IN').format(amount.toInt())}';
    }
    return '$symbol${NumberFormat('#,##0.##', 'en_IN').format(amount)}';
  }

  void _openOfferRazorpayCheckout(OfferClaimSessionEntity session) {
    if (_openedRazorpaySubId == session.razorpaySubscriptionId) return;
    _openedRazorpaySubId = session.razorpaySubscriptionId;

    final introText = _formatAmount(
      session.introductoryAmount,
      session.currency,
    );
    final recurText = _formatAmount(session.recurringAmount, session.currency);

    RazorpayService.instance.openSubscriptionCheckout(
      key: session.razorpayKeyId,
      subscriptionId: session.razorpaySubscriptionId,
      name: 'Peers Global Unity',
      description:
          'Intro $introText, then $recurText (${session.billingInterval})',
      allowedMethods: session.allowedMethods,
      prefillName: session.prefillName,
      prefillEmail: session.prefillEmail,
      prefillContact: session.prefillContact,
      onSuccess: (response) {
        _openedRazorpaySubId = null;
        if (!mounted) return;
        context.read<OffersBloc>().add(
          OfferAuthorizationVerified(
            subscriptionId: session.subscriptionId,
            razorpayPaymentId: response.paymentId ?? '',
            razorpaySubscriptionId: session.razorpaySubscriptionId,
            razorpaySignature: response.signature ?? '',
          ),
        );
      },
      onError: (response) {
        _openedRazorpaySubId = null;
        if (!mounted) return;
        context.read<OffersBloc>().add(
          OfferAuthorizationFailed(message: response.message),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return BlocConsumer<OffersBloc, OffersState>(
      listener: (context, state) {
        if (state.claimSession != null) {
          _openOfferRazorpayCheckout(state.claimSession!);
        }

        if (state.justActivated) {
          try {
            context.read<ProfileBloc>().add(const ProfileRefreshRequested());
          } catch (_) {}
          try {
            context.read<AutoPayBloc>().add(
              const AutoPayLoadRequested(silent: true),
            );
          } catch (_) {}
          if (state.infoMessage != null && state.infoMessage!.isNotEmpty) {
            AppSnackBar.showSuccess(context, state.infoMessage!);
          }
          context.read<OffersBloc>().add(const OfferTransientCleared());
          return;
        }

        if (state.infoMessage != null && state.infoMessage!.isNotEmpty) {
          AppSnackBar.showInfo(context, state.infoMessage!);
          context.read<OffersBloc>().add(const OfferTransientCleared());
        } else if (state.errorMessage != null &&
            state.errorMessage!.isNotEmpty) {
          AppSnackBar.showError(context, state.errorMessage!);
          context.read<OffersBloc>().add(const OfferTransientCleared());
        }
      },
      builder: (context, state) {
        final offer = state.primaryOffer;
        if (offer == null || !offer.isEligible) {
          return const SizedBox.shrink();
        }
        if (state.mySubscription?.hasLiveSubscription == true) {
          return const SizedBox.shrink();
        }

        final selectedPlan = state.selectedPlan;
        final isBusy =
            state.status == OffersStatus.busy || state.isConfirmingPayment;
        final introAmountText = _formatAmount(
          offer.introductoryAmount,
          offer.currency,
        );
        final recurringAmount =
            selectedPlan?.recurringAmount ?? offer.defaultRecurringAmount;
        final recurringBilling =
            selectedPlan?.billingCycle ?? offer.billingCycle;
        final recurringAmountText = _formatAmount(
          recurringAmount,
          offer.currency,
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColor.primaryBlue.withValues(alpha: 0.45),
              width: 1.4,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColor.primaryBlue.withValues(alpha: isDark ? 0.14 : 0.06),
                AppColor.primaryPink.withValues(alpha: isDark ? 0.08 : 0.03),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColor.brandGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      offer.code.isNotEmpty ? offer.code : offer.name,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColor.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      offer.name,
                      style: AppTypography.titleSmall.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$introAmountText for ${offer.introductoryDurationLabel}',
                style: AppTypography.displaySmall.copyWith(
                  color: textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Then $recurringAmountText $recurringBilling',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (offer.description != null &&
                  offer.description!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  offer.description!,
                  style: AppTypography.bodySmall.copyWith(color: textSecondary),
                ),
              ],
              if (offer.eligiblePlans.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Choose recurring plan after offer:',
                  style: AppTypography.labelMedium.copyWith(
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final plans = offer.eligiblePlans;
                    final useRow = plans.length <= 3;

                    Widget buildPlanCard(OfferEligiblePlanEntity plan) {
                      final isSelected = selectedPlan?.id == plan.id;
                      final planPrice = _formatAmount(
                        plan.recurringAmount,
                        offer.currency,
                      );

                      return GestureDetector(
                        onTap: isBusy
                            ? null
                            : () => context.read<OffersBloc>().add(
                                OfferPlanSelected(plan.id),
                              ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.all(isSelected ? 1.6 : 0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: isSelected
                                ? AppColor.brandGradient
                                : null,
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColor.primaryBlue.withValues(
                                        alpha: 0.18,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(
                                isSelected ? 12.4 : 14,
                              ),
                              border: isSelected
                                  ? null
                                  : Border.all(color: borderColor),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  plan.name,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: isSelected
                                        ? AppColor.primaryBlue
                                        : textPrimary,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    planPrice,
                                    style: AppTypography.titleMedium.copyWith(
                                      color: isSelected
                                          ? AppColor.primaryBlue
                                          : textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  plan.billingCycle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.labelSmall.copyWith(
                                    color: textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? AppColor.brandGradient
                                        : null,
                                    color: isSelected
                                        ? null
                                        : borderColor.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isSelected ? 'Selected' : 'Select',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: isSelected
                                          ? AppColor.white
                                          : textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    if (useRow) {
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: List.generate(plans.length, (index) {
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: index == 0 ? 0 : 4,
                                  right: index == plans.length - 1 ? 0 : 4,
                                ),
                                child: buildPlanCard(plans[index]),
                              ),
                            );
                          }),
                        ),
                      );
                    }

                    final cardWidth = ((constraints.maxWidth) / 2.8).clamp(
                      108.0,
                      130.0,
                    );
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: List.generate(plans.length, (index) {
                            return Container(
                              width: cardWidth,
                              margin: EdgeInsets.only(
                                right: index == plans.length - 1 ? 0 : 8,
                              ),
                              child: buildPlanCard(plans[index]),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: (isBusy || selectedPlan == null)
                      ? null
                      : () {
                          context.read<OffersBloc>().add(
                            OfferClaimRequested(
                              offerId: offer.id,
                              selectedPlanId: selectedPlan.id,
                            ),
                          );
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: AppColor.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Claim Offer'),
                ),
              ),
              if (offer.termsText != null && offer.termsText!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  offer.termsText!,
                  style: AppTypography.bodySmall.copyWith(
                    color: textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
