import 'package:flutter/material.dart';
import 'planner_template.dart';

/// Dates that matter to a business. The date is a starting point to adjust.
const plannerMilestoneTemplates = <PlannerTemplate>[
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Quarterly business review',
    chip: 'Quarterly review',
    hint: 'Look at numbers and reset the plan',
    icon: Icons.insights_outlined,
    inDays: 90,
    reminders: [7, 1],
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Contract or licence renewal',
    chip: 'Renewal',
    hint: 'Renew before it lapses',
    icon: Icons.autorenew_outlined,
    inDays: 180,
    reminders: [14, 7],
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Product or service launch',
    chip: 'Launch',
    hint: 'The day you go live',
    icon: Icons.rocket_launch_outlined,
    inDays: 60,
    reminders: [7, 1],
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Tax or GST filing',
    chip: 'Tax filing',
    hint: 'File on time and avoid penalties',
    icon: Icons.account_balance_outlined,
    inDays: 30,
    reminders: [7, 3],
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Client onboarding complete',
    chip: 'Onboarding',
    hint: 'New client fully set up',
    icon: Icons.how_to_reg_outlined,
    inDays: 14,
    reminders: [3, 1],
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.milestone,
    title: 'Business anniversary',
    chip: 'Anniversary',
    hint: 'Celebrate every year',
    icon: Icons.cake_outlined,
    inDays: 365,
    reminders: [7],
    isYearly: true,
  ),
];
