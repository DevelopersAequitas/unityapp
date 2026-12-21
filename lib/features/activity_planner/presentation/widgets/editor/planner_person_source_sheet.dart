import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/common_peer_selector_sheet.dart';
import '../../../../../core/widgets/contact_picker_sheet.dart';
import '../../../domain/entities/planner_person_entity.dart';
import '../../utils/planner_palette.dart';
import 'planner_manual_person_sheet.dart';

enum _Source { peers, phone, manual }

/// Where to find the person: My connections, phone contacts or by hand.
/// Contacts access is asked only when the member picks that source.
class PlannerPersonSourceSheet {
  const PlannerPersonSourceSheet._();

  static Future<PlannerPersonEntity?> pick(BuildContext context) async {
    final source = await showModalBottomSheet<_Source>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _SourceList(),
    );
    if (source == null || !context.mounted) return null;
    switch (source) {
      case _Source.peers:
        final peer = await CommonPeerSelectorSheet.show(
          context,
          title: 'My connections',
          requirePro: false,
        );
        if (peer == null) return null;
        return PlannerPersonEntity(
          id: peer.id,
          name: peer.displayName,
          company: peer.companyName,
          photoUrl: peer.profilePhotoUrl,
        );
      case _Source.phone:
        final c = await ContactPickerSheet.pickContact(context);
        if (c == null) return null;
        return PlannerPersonEntity(
          id: '',
          name: c.name,
          phone: c.phone,
          company: c.company,
        );
      case _Source.manual:
        return PlannerManualPersonSheet.show(context);
    }
  }
}

class _SourceList extends StatelessWidget {
  const _SourceList();

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    Widget tile(IconData icon, String title, String subtitle, _Source s) =>
        ListTile(
          minTileHeight: 56,
          leading: Icon(icon, size: 24, color: p.accent),
          title: Text(
            title,
            style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          ),
          subtitle: Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          onTap: () => Navigator.pop(context, s),
        );
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          tile(
            Icons.people_outline,
            'My connections',
            'Search your saved Peers',
            _Source.peers,
          ),
          tile(
            Icons.contacts_outlined,
            'Phone contacts',
            'Asks for contacts access only now',
            _Source.phone,
          ),
          tile(
            Icons.edit_outlined,
            'Enter manually',
            'Use this if access is declined',
            _Source.manual,
          ),
        ],
      ),
    );
  }
}
