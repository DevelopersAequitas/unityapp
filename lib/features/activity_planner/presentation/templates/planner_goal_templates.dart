import 'package:flutter/material.dart';
import 'planner_template.dart';

/// Goals built on the measures Peers can already track.
const plannerGoalTemplates = <PlannerTemplate>[
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Grow sales this quarter',
    chip: 'Grow sales',
    hint: 'Track deal value',
    icon: Icons.trending_up,
    measureKey: 'deal_value',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Win new customers',
    chip: 'New customers',
    hint: 'Count new customers',
    icon: Icons.person_add_alt_outlined,
    measureKey: 'new_customers',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Expand my network',
    chip: 'Grow network',
    hint: 'Count new connections',
    icon: Icons.hub_outlined,
    measureKey: 'connections',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Meet more peers one-to-one',
    chip: 'One-to-ones',
    hint: 'Count one-to-one meetings',
    icon: Icons.forum_outlined,
    measureKey: 'one_to_ones',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Give more referrals',
    chip: 'Give referrals',
    hint: 'Count referrals you give',
    icon: Icons.volunteer_activism_outlined,
    measureKey: 'referrals_given',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Receive more referrals',
    chip: 'Get referrals',
    hint: 'Count referrals you receive',
    icon: Icons.move_to_inbox_outlined,
    measureKey: 'referrals_received',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Collect outstanding payments',
    chip: 'Collect payments',
    hint: 'Bring the balance down',
    icon: Icons.payments_outlined,
    measureKey: 'outstanding_balance',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.goal,
    title: 'Open a new branch',
    chip: 'New branch',
    hint: 'A yes-or-no goal',
    icon: Icons.storefront_outlined,
    measureKey: 'open_branch',
  ),
];
