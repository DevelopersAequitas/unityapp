import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/autopay_entities.dart';
import '../../domain/entities/membership_plan_entity.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/autopay_state.dart';
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';
import '../screens/autopay_payments_screen.dart';

/// True when the user has a running AutoPay subscription that can be managed
/// (as opposed to none, still being set up, or already ended).
bool hasManageableSubscription(AutoPayState s) {
  final sub = s.currentSubscription;
  if (sub == null) return false;
  if (sub.isEnded || sub.isPendingSetup) return false;
  return sub.displayStatus != 'abandoned';
}

enum _PlanChange { current, upgrade, downgrade }

/// Shown instead of the buy flow once the user is subscribed: their current
/// plan, plus every other plan labelled Upgrade / Downgrade. Choosing one
/// switches the plan for the next billing cycle.
class ManageSubscriptionSection extends StatelessWidget {
  const ManageSubscriptionSection({super.key, required this.plans});

  final List<MembershipPlanEntity> plans;

  String? _date(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final dt = DateTime.tryParse(iso)?.toLocal();
    return dt == null ? null : DateFormat('d MMM yyyy').format(dt);
  }

  MembershipPlanEntity? _currentPlan(AutoPaySubscriptionEntity sub) {
    for (final p in plans) {
      if (p.id == sub.membershipPlanId) return p;
    }
    return null;
  }

  _PlanChange _relation(
    MembershipPlanEntity plan,
    MembershipPlanEntity? current,
    AutoPaySubscriptionEntity sub,
  ) {
    if (plan.id == sub.membershipPlanId) return _PlanChange.current;
    if (current == null) return _PlanChange.upgrade;
    if (plan.effectiveMonths != current.effectiveMonths) {
      return plan.effectiveMonths > current.effectiveMonths
          ? _PlanChange.upgrade
          : _PlanChange.downgrade;
    }
    return plan.effectiveTotalAmount >= current.effectiveTotalAmount
        ? _PlanChange.upgrade
        : _PlanChange.downgrade;
  }

  String _periodLine(MembershipPlanEntity p) {
    final m = p.effectiveMonths;
    if (m <= 1) return 'Renews every month';
    if (m == 12) return 'Renews every year';
    if (m % 12 == 0) return 'Renews every ${m ~/ 12} years';
    return 'Renews every $m months';
  }

  Future<void> _confirmChange(
    BuildContext context,
    MembershipPlanEntity plan,
    _PlanChange kind,
    AutoPaySubscriptionEntity sub,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final when = _date(sub.nextChargeAt) ?? _date(sub.paidThrough);
    final label = kind == _PlanChange.upgrade ? 'Upgrade' : 'Downgrade';

    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          20 + MediaQuery.of(ctx).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkSurface : AppColor.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSec.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '$label to ${plan.displayTitle}?',
              style: AppTypography.titleMedium.copyWith(
                color: textPri,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _line(
              Icons.check_circle_outline_rounded,
              'Your current plan stays active${when != null ? ' until $when' : ' for this billing period'}.',
              textPri,
            ),
            _line(
              Icons.autorenew_rounded,
              'After that you\'ll be charged ${plan.formattedMonthlyInclGst}/month '
              'incl. GST via AutoPay.',
              textPri,
            ),
            _line(
              Icons.payments_outlined,
              'Nothing is charged today.',
              textPri,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColor.primaryBlue,
                  foregroundColor: AppColor.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Confirm $label',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(
                  'Keep current plan',
                  style: TextStyle(color: textSec),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (ok == true && context.mounted) {
      context.read<OffersBloc>().add(
        OfferChangePlanRequested(
          subscriptionId: sub.id,
          selectedPlanId: plan.id,
        ),
      );
    }
  }

  Widget _line(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColor.primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMedium.copyWith(
                color: color,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final surface = isDark ? AppColor.darkSurface : AppColor.white;

    return MultiBlocListener(
      listeners: [
        BlocListener<OffersBloc, OffersState>(
          listenWhen: (a, b) =>
              a.errorMessage != b.errorMessage ||
              a.infoMessage != b.infoMessage,
          listener: (context, state) {
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              AppSnackBar.showError(context, state.errorMessage!);
              context.read<OffersBloc>().add(const OfferTransientCleared());
            } else if (state.infoMessage != null &&
                state.infoMessage!.isNotEmpty) {
              AppSnackBar.showSuccess(context, state.infoMessage!);
              context.read<OffersBloc>().add(const OfferTransientCleared());
              context.read<AutoPayBloc>().add(
                const AutoPayLoadRequested(silent: true),
              );
            }
          },
        ),
      ],
      child: BlocBuilder<AutoPayBloc, AutoPayState>(
        builder: (context, apState) {
          final sub = apState.currentSubscription;
          if (sub == null) return const SizedBox.shrink();
          final current = _currentPlan(sub);
          final busy = context.select<OffersBloc, bool>(
            (b) => b.state.status == OffersStatus.busy,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusStrip(sub, textPri: textPri, textSec: textSec),
              const SizedBox(height: 10),
              for (final plan in plans)
                _planCard(
                  context,
                  plan: plan,
                  kind: _relation(plan, current, sub),
                  sub: sub,
                  busy: busy,
                  textPri: textPri,
                  textSec: textSec,
                  border: border,
                  surface: surface,
                ),
              const SizedBox(height: 2),
              Text(
                'A new plan starts at your next billing date. '
                'Nothing is charged today.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: textSec,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AutoPayPaymentsScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text(
                    'Billing history',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: AppColor.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (sub.canCancel)
                Center(
                  child: TextButton(
                    onPressed: () => _confirmCancel(context, sub),
                    child: Text(
                      'Cancel AutoPay',
                      style: AppTypography.bodySmall.copyWith(
                        color: textSec,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _statusStrip(
    AutoPaySubscriptionEntity sub, {
    required Color textPri,
    required Color textSec,
  }) {
    final warn = sub.isPastDue || sub.isHalted;
    final color = warn
        ? AppColor.primaryPink
        : (sub.isCancelScheduled || sub.isPaused
              ? const Color(0xFFF59E0B)
              : const Color(0xFF10B981));
    final next = _date(sub.nextChargeAt);
    final access = _date(sub.accessEndsAt) ?? _date(sub.paidThrough);
    final text = sub.isPastDue
        ? 'Payment failed – update your payment method'
        : sub.isHalted
        ? 'AutoPay stopped${access != null ? ' · access until $access' : ''}'
        : sub.isCancelScheduled
        ? 'Ending${access != null ? ' · access until $access' : ''}'
        : sub.isPaused
        ? 'Membership paused'
        : 'Active${next != null ? ' · next payment $next' : ''}';
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: textPri,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _planCard(
    BuildContext context, {
    required MembershipPlanEntity plan,
    required _PlanChange kind,
    required AutoPaySubscriptionEntity sub,
    required bool busy,
    required Color textPri,
    required Color textSec,
    required Color border,
    required Color surface,
  }) {
    final isCurrent = kind == _PlanChange.current;
    final isUp = kind == _PlanChange.upgrade;
    final accent = isCurrent
        ? const Color(0xFF10B981)
        : (isUp ? AppColor.primaryBlue : const Color(0xFFD97706));
    final label = isCurrent ? 'Current plan' : (isUp ? 'Upgrade' : 'Downgrade');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isCurrent
            ? AppColor.primaryBlue.withValues(alpha: 0.05)
            : surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: isCurrent || busy
              ? null
              : () => _confirmChange(context, plan, kind, sub),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCurrent ? AppColor.primaryBlue : border,
                width: isCurrent ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: textPri,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _periodLine(plan),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: textSec,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: plan.formattedMonthlyInclGst,
                        style: AppTypography.titleSmall.copyWith(
                          color: textPri,
                          fontWeight: FontWeight.w800,
                        ),
                        children: [
                          TextSpan(
                            text: '/mo',
                            style: AppTypography.bodySmall.copyWith(
                              color: textSec,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: accent,
                          ),
                        if (isCurrent) const SizedBox(width: 3),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        if (!isCurrent)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: accent,
                          ),
                      ],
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
}
