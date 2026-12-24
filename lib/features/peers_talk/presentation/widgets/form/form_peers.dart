import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/discussion_form_state.dart';
import '../../discussion_colors.dart';
import 'peer_search_field.dart';
import 'peer_search_results.dart';
import 'selected_guests.dart';

class FormPeers extends StatelessWidget {
  const FormPeers(this.state, {super.key});
  final DiscussionFormState state;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.panel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.isPrivate
                    ? 'Invite Peers'
                    : 'Choose speakers and moderators',
                style: AppTypography.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                state.isPrivate
                    ? 'Search Peers to invite to this GD.'
                    : 'Search Peers to choose who speaks or moderates.',
                style: AppTypography.bodySmall.copyWith(color: colors.muted),
              ),
              const SizedBox(height: 12),
              const PeerSearchField(),
            ],
          ),
        ),
        PeerSearchResults(guestIds: state.guests.keys.toSet()),
        if (state.guests.isNotEmpty) SelectedGuests(state.guests.values),
      ],
    );
  }
}
