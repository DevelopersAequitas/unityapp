import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/autopay_entities.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/autopay_state.dart';
import '../screens/autopay_payments_screen.dart';

class AutoPayMembershipSection extends StatefulWidget {
  const AutoPayMembershipSection({
    super.key,
    this.existingPlanIds = const {},
    this.showHistoryButton = true,
    this.cancelOnly = false,
  });

  final Set<String> existingPlanIds;
  final bool showHistoryButton;
  final bool cancelOnly;

  @override
  State<AutoPayMembershipSection> createState() =>
      _AutoPayMembershipSectionState();
}

class _AutoPayMembershipSectionState extends State<AutoPayMembershipSection> {
  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('d MMM yyyy').format(dt);
  }

  String _statusHeadline(AutoPaySubscriptionEntity sub) {
    final nextCharge = _formatDate(sub.nextChargeAt);
    final offerEnd = _formatDate(sub.offerEndsAt);
    final graceEnd = _formatDate(sub.graceEndsAt);
    final accessEnd = _formatDate(sub.accessEndsAt);

    switch (sub.displayStatus) {
      case 'pending_authorization':
        return 'AutoPay setup not finished';
      case 'verifying':
        return 'Confirming your authorization';
      case 'scheduled':
        return 'First automatic payment on $nextCharge';
      case 'trialing':
        return 'Free trial until $offerEnd, then ${sub.recurringAmountText} ${sub.frequencyText}';
      case 'promotional':
        return 'Offer period until $offerEnd, then ${sub.recurringAmountText} ${sub.frequencyText}';
      case 'active':
        return 'Next payment on $nextCharge';
      case 'past_due':
        return 'Payment failed. Access until $graceEnd';
      case 'halted':
        return 'AutoPay stopped. Access until $graceEnd';
      case 'paused':
        return 'AutoPay is paused';
      case 'cancel_scheduled':
        return 'No further payments. Active until $accessEnd';
      case 'cancelled':
      case 'completed':
      case 'expired':
        return 'AutoPay ended';
      default:
        return sub.displayStatus;
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    AutoPaySubscriptionEntity sub,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel AutoPay?'),
        content: const Text(
          'No further automatic payments. Fees already paid are not refunded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep AutoPay'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColor.primaryPink,
            ),
            child: const Text('Cancel AutoPay'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AutoPayBloc>().add(
        AutoPayCancelRequested(subscriptionId: sub.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AutoPayBloc, AutoPayState>(
      listener: (context, state) async {
        if (state.paymentMethodUrl != null &&
            state.paymentMethodUrl!.isNotEmpty) {
          final uri = Uri.tryParse(state.paymentMethodUrl!);
          if (uri != null) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
          if (context.mounted) {
            context.read<AutoPayBloc>().add(const AutoPayTransientCleared());
          }
        }

        if (state.infoMessage != null && state.infoMessage!.isNotEmpty) {
          AppSnackBar.showInfo(context, state.infoMessage!);
        }
      },
      builder: (context, state) {
        if (!state.enabled) {
          return const SizedBox.shrink();
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final surfaceColor = isDark
            ? AppColor.darkSurface
            : AppColor.lightSurface;
        final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
        final textPrimary = isDark
            ? AppColor.darkTextPrimary
            : AppColor.lightTextPrimary;
        final textSecondary = isDark
            ? AppColor.darkTextSecondary
            : AppColor.lightTextSecondary;

        if (state.status == AutoPayStatus.loading &&
            state.currentSubscription == null &&
            state.plans.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final sub = state.currentSubscription;
        if (widget.cancelOnly) {
          if (sub == null || !sub.canCancel) {
            return const SizedBox.shrink();
          }
          return Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _confirmCancel(context, sub),
              style: TextButton.styleFrom(
                foregroundColor: AppColor.primaryPink,
              ),
              child: const Text('Cancel AutoPay'),
            ),
          );
        }

        final showPlans =
            sub == null ||
            sub.isEnded; // abandoned, cancelled, completed, expired
        final unmatchedPlans = state.plans
            .where((p) => !widget.existingPlanIds.contains(p.membershipPlanId))
            .toList();
        final hasVisibleStatusCard =
            sub != null && sub.displayStatus != 'abandoned';
        final hasContent =
            state.blocked != null ||
            hasVisibleStatusCard ||
            (showPlans && unmatchedPlans.isNotEmpty);

        // If AutoPay is available on the existing "Choose Your Plan" cards and
        // there is no active/pending subscription yet, keep only a compact
        // AutoPay History link instead of duplicating the plan card.
        if (!hasContent) {
          if (!widget.showHistoryButton) {
            return const SizedBox.shrink();
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AutoPay available on marked plans',
                style: AppTypography.bodySmall.copyWith(color: textSecondary),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AutoPayPaymentsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.history, size: 16),
                label: const Text('History'),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'AutoPay',
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                if (widget.showHistoryButton)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AutoPayPaymentsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history, size: 18),
                    label: const Text('History'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (state.blocked != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  state.blocked!.message,
                  style: AppTypography.bodyMedium.copyWith(
                    color: textSecondary,
                  ),
                ),
              ),

            if (sub != null && sub.displayStatus != 'abandoned') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (sub.isPastDue || sub.isHalted)
                        ? AppColor.primaryPink
                        : borderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.planName,
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _statusHeadline(sub),
                      style: AppTypography.bodyMedium.copyWith(
                        color: (sub.isPastDue || sub.isHalted)
                            ? AppColor.primaryPink
                            : textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (sub.isPendingSetup)
                          FilledButton(
                            onPressed: () {
                              context.read<AutoPayBloc>().add(
                                AutoPayDirectCheckoutRequested(
                                  sub.membershipPlanId,
                                ),
                              );
                            },
                            child: const Text('Continue setup'),
                          ),
                        if (sub.isVerifying)
                          OutlinedButton(
                            onPressed: () {
                              context.read<AutoPayBloc>().add(
                                AutoPaySubscriptionRefreshed(sub.id),
                              );
                            },
                            child: const Text('Refresh'),
                          ),
                        if (sub.canUpdatePaymentMethod)
                          FilledButton(
                            onPressed: () {
                              context.read<AutoPayBloc>().add(
                                AutoPayPaymentMethodLinkRequested(sub.id),
                              );
                            },
                            child: const Text('Update payment method'),
                          ),
                        if (sub.canCancel)
                          OutlinedButton(
                            onPressed: () => _confirmCancel(context, sub),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColor.primaryPink,
                            ),
                            child: const Text('Cancel'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (showPlans && state.blocked == null && unmatchedPlans.isNotEmpty)
              ...unmatchedPlans.map(
                (plan) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.planName,
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${plan.recurringAmountText} ${plan.frequencyText}',
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColor.primaryBlue,
                              ),
                            ),
                            if (plan.todayNote != null &&
                                plan.todayNote!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                plan.todayNote!,
                                style: AppTypography.bodySmall.copyWith(
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: state.status == AutoPayStatus.busy
                            ? null
                            : () {
                                context.read<AutoPayBloc>().add(
                                  AutoPayDirectCheckoutRequested(
                                    plan.membershipPlanId,
                                  ),
                                );
                              },
                        child: Text(
                          sub != null &&
                                  (sub.displayStatus == 'cancelled' ||
                                      sub.displayStatus == 'completed' ||
                                      sub.displayStatus == 'expired')
                              ? 'Start again'
                              : 'Start',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
