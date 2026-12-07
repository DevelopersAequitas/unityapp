import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/membership_plan_entity.dart';

/// Whether a plan should be highlighted as the "Best Deal" (annual / popular).
bool isBestDealPlan(MembershipPlanEntity plan) {
  final name = plan.name.toLowerCase();
  return plan.isPopular ||
      plan.effectiveMonths == 12 ||
      plan.planCode == '013' ||
      (name.contains('year') && !name.contains('2'));
}

/// Whether [plan] is the plan the signed-in Pro user is currently on.
bool isCurrentUserPlan(
  MembershipPlanEntity plan, {
  required bool isPro,
  required String? userPlanCode,
}) {
  if (!isPro) return false;
  return userPlanCode == plan.planCode ||
      userPlanCode == plan.id ||
      (userPlanCode == null && plan.planCode == '012');
}

/// Percentage saved per month versus the cheapest-per-month short plan.
int? _savingsPercent(
  MembershipPlanEntity plan,
  List<MembershipPlanEntity> all,
) {
  if (plan.isFree || plan.effectiveMonths <= 1) return null;
  final shortest = all.where((p) => !p.isFree && p.effectiveMonths == 1);
  if (shortest.isEmpty) return null;
  final base =
      shortest.first.effectiveTotalAmount / shortest.first.effectiveMonths;
  if (base <= 0) return null;
  final pct =
      ((1 - (plan.effectiveTotalAmount / plan.effectiveMonths) / base) * 100)
          .round();
  return pct >= 1 ? pct : null;
}

class PaywallPlansSection extends StatelessWidget {
  final List<MembershipPlanEntity> plans;
  final int selectedIndex;
  final String? userPlanCode;
  final bool isPro;
  final Set<String> autoPayPlanIds;
  final ValueChanged<int> onSelect;

  const PaywallPlansSection({
    super.key,
    required this.plans,
    required this.selectedIndex,
    required this.userPlanCode,
    required this.isPro,
    required this.autoPayPlanIds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeIndex = selectedIndex.clamp(0, plans.length - 1);
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your plan',
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: textPri,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < plans.length; i++)
            _PlanTile(
              plan: plans[i],
              isSelected: i == safeIndex,
              isCurrent: isCurrentUserPlan(
                plans[i],
                isPro: isPro,
                userPlanCode: userPlanCode,
              ),
              hasAutoPay: autoPayPlanIds.contains(plans[i].id),
              savingsPercent: _savingsPercent(plans[i], plans),
              isDark: isDark,
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(i);
              },
            ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final MembershipPlanEntity plan;
  final bool isSelected;
  final bool isCurrent;
  final bool hasAutoPay;
  final int? savingsPercent;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanTile({
    required this.plan,
    required this.isSelected,
    required this.isCurrent,
    required this.hasAutoPay,
    required this.savingsPercent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final surface = isDark ? AppColor.darkSurface : AppColor.white;

    final bestDeal = isBestDealPlan(plan);
    final String? badge = isCurrent
        ? 'Current'
        : (bestDeal ? 'Best deal' : (hasAutoPay ? 'AutoPay' : null));
    final Color badgeColor = isCurrent
        ? const Color(0xFF10B981)
        : (bestDeal ? const Color(0xFF7C3AED) : AppColor.primaryBlue);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${plan.displayTitle}, ${plan.formattedMonthlyInclGst} per month',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColor.primaryBlue.withValues(alpha: isDark ? 0.16 : 0.05)
                : surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColor.primaryBlue : border,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              _RadioDot(isSelected: isSelected, idleColor: textSec),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        plan.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: textPri,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      _Pill(label: badge, color: badgeColor),
                    ],
                    if (savingsPercent != null) ...[
                      const SizedBox(width: 6),
                      _Pill(
                        label: '-$savingsPercent%',
                        color: const Color(0xFF059669),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool isSelected;
  final Color idleColor;

  const _RadioDot({required this.isSelected, required this.idleColor});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? AppColor.white : Colors.transparent,
        border: Border.all(
          color: isSelected
              ? AppColor.primaryBlue
              : idleColor.withValues(alpha: 0.6),
          width: isSelected ? 5 : 1.5,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Sticky bottom bar: shows the amount payable for the selected plan and
/// the primary call-to-action.
class PaywallCheckoutBar extends StatelessWidget {
  final MembershipPlanEntity plan;
  final bool isCurrentPlan;
  final bool isBusy;
  final bool showAutoPayNote;
  final VoidCallback onPressed;

  const PaywallCheckoutBar({
    super.key,
    required this.plan,
    required this.isCurrentPlan,
    required this.isBusy,
    required this.showAutoPayNote,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '${plan.displayTitle} plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(color: textSec),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text.rich(
                    TextSpan(
                      text: plan.formattedMonthlyInclGst,
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        color: textPri,
                      ),
                      children: [
                        TextSpan(
                          text: ' /month incl. GST',
                          style: AppTypography.bodySmall.copyWith(
                            color: textSec,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: isBusy ? null : onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: AppColor.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColor.white,
                          ),
                        )
                      : Text(
                          isCurrentPlan
                              ? 'Renew · ${plan.formattedMonthlyInclGst}/month'
                              : 'Continue · ${plan.formattedMonthlyInclGst}/month',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 12, color: textSec),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      showAutoPayNote
                          ? 'Secure payment via Razorpay · AutoPay renews each period until cancelled'
                          : 'Secure payment via Razorpay · UPI, cards & netbanking',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSec,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
