import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_form_bloc.dart';
import '../../bloc/discussion_form_event.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../peers/domain/entities/peer_entity.dart';
import '../../../../peers/presentation/widgets/peer_card.dart';
import '../../../domain/entities/discussion_guest_entity.dart';
import '../../bloc/peer_search_bloc.dart';
import '../../bloc/peer_search_event.dart';
import '../../discussion_colors.dart';
import 'guest_role_sheet.dart';

/// A Peer in the form. Tapping it chooses their role.
class GuestCard extends StatelessWidget {
  const GuestCard(this.peer, {super.key, this.role});
  final PeerEntity peer;
  final DiscussionGuestRole? role;

  Future<void> _chooseRole(BuildContext context) async {
    final form = context.read<DiscussionFormBloc>();
    final search = context.read<PeerSearchBloc>();
    final choice = await showGuestRoleSheet(
      context,
      peer,
      selected: role,
      isPrivate: form.state.isPrivate,
    );
    if (choice == null || form.isClosed) return;
    form.add(FormGuestSelected(peer, choice));
    search.add(const PeerSearchCleared());
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Column(
      children: [
        PeerCard(
          peer: peer,
          isHighlighted: role != null,
          showActions: false,
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onBookmark: () {},
          onTap: () => _chooseRole(context),
        ),
        if (role case final role?)
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(right: 12, bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: colors.accentFill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                guestRoleLabel(role),
                style: AppTypography.labelMedium.copyWith(color: colors.ink),
              ),
            ),
          ),
      ],
    );
  }
}
