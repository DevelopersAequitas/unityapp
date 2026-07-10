import 'package:flutter/material.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/presentation/widgets/subscription_plan_card.dart';

class SubscriptionPlansOptions extends StatelessWidget {
  final List<SubscriptionPlan> plans;
  final String? selectedPlanCode;
  final ValueChanged<String> onPlanSelected;

  const SubscriptionPlansOptions({
    super.key,
    required this.plans,
    required this.selectedPlanCode,
    required this.onPlanSelected,
  });

  @override
  Widget build(BuildContext context) {
    // Map plans to left, middle, right slots based on price/interval to align with monthly plan selected in the middle
    SubscriptionPlan? leftPlan;
    SubscriptionPlan? middlePlan;
    SubscriptionPlan? rightPlan;

    for (final plan in plans) {
      final name = plan.name.toLowerCase();
      if (name.contains('month') || name.contains('monthly')) {
        middlePlan = plan;
      } else if (name.contains('year') ||
          name.contains('yearly') ||
          name.contains('annual')) {
        leftPlan = plan;
      } else {
        rightPlan = plan;
      }
    }

    // Build a unique list of ordered plans to prevent duplicate cards/selections
    final orderedPlans = <SubscriptionPlan>[];
    final addedCodes = <String>{};

    void addPlanIfUnique(SubscriptionPlan? plan) {
      if (plan != null && !addedCodes.contains(plan.code)) {
        orderedPlans.add(plan);
        addedCodes.add(plan.code);
      }
    }

    addPlanIfUnique(leftPlan);
    addPlanIfUnique(middlePlan);
    addPlanIfUnique(rightPlan);

    // Add any remaining plans that weren't mapped
    for (final plan in plans) {
      addPlanIfUnique(plan);
    }

    return Column(
      children: [
        for (int i = 0; i < orderedPlans.length; i++)
          SubscriptionPlanCard(
            plan: orderedPlans[i],
            isSelected: selectedPlanCode == orderedPlans[i].code,
            onTap: () => onPlanSelected(orderedPlans[i].code),
          ),
      ],
    );
  }
}
