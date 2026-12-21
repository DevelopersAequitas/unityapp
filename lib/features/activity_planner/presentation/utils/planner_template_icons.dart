import 'package:flutter/material.dart';

/// The icons the admin panel can choose for a suggestion, by name. A name the
/// app does not know shows a plain icon, so a new name never breaks a chip.
class PlannerTemplateIcons {
  const PlannerTemplateIcons._();

  static const IconData fallback = Icons.bolt_outlined;

  static const Map<String, IconData> _icons = {
    'account_balance': Icons.account_balance_outlined,
    'autorenew': Icons.autorenew_outlined,
    'badge': Icons.badge_outlined,
    'cake': Icons.cake_outlined,
    'description': Icons.description_outlined,
    'event_note': Icons.event_note_outlined,
    'fact_check': Icons.fact_check_outlined,
    'favorite': Icons.favorite_border,
    'flag': Icons.flag_outlined,
    'forum': Icons.forum_outlined,
    'group_add': Icons.group_add_outlined,
    'groups': Icons.groups_outlined,
    'handshake': Icons.handshake_outlined,
    'how_to_reg': Icons.how_to_reg_outlined,
    'hub': Icons.hub_outlined,
    'insights': Icons.insights_outlined,
    'mic': Icons.mic_none_outlined,
    'move_to_inbox': Icons.move_to_inbox_outlined,
    'payments': Icons.payments_outlined,
    'people': Icons.people_outline,
    'person_add': Icons.person_add_alt_outlined,
    'rate_review': Icons.rate_review_outlined,
    'receipt_long': Icons.receipt_long_outlined,
    'record_voice_over': Icons.record_voice_over_outlined,
    'rocket_launch': Icons.rocket_launch_outlined,
    'storefront': Icons.storefront_outlined,
    'support_agent': Icons.support_agent_outlined,
    'trending_up': Icons.trending_up,
    'volunteer_activism': Icons.volunteer_activism_outlined,
  };

  static IconData of(String key) =>
      _icons[key.trim().toLowerCase()] ?? fallback;
}
