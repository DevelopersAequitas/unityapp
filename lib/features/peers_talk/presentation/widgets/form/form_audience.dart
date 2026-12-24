import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_form_bloc.dart';
import '../../bloc/discussion_form_event.dart';
import '../../bloc/discussion_form_state.dart';
import '../discussion_choice_chip.dart';

class FormAudience extends StatelessWidget {
  const FormAudience(this.state, {super.key});
  final DiscussionFormState state;

  String get _explanation {
    final anyIndustry = state.draft.industryId == null;
    if (state.isPrivate) {
      return anyIndustry
          ? 'Only Peers you invite can join.'
          : 'Only invited Peers in the selected industry can join.';
    }
    return anyIndustry
        ? 'Any Peer can join, without an invitation.'
        : 'All Peers can see this GD. Only Peers in the selected industry can join.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Who can join?', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final MapEntry(key: scope, value: label) in {
              'public': 'All Peers',
              if (state.canInvite) 'private': 'Invite only',
            }.entries)
              DiscussionChoiceChip(
                label: label,
                selected: state.draft.scope == scope,
                onTap: () => context.read<DiscussionFormBloc>().add(
                  FormScopeSelected(scope),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _explanation,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
