import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_form_bloc.dart';
import '../../bloc/discussion_form_event.dart';
import '../../bloc/discussion_form_state.dart';
import '../../discussion_colors.dart';
import '../discussion_choice.dart';
import 'form_field_decoration.dart';

class FormDetails extends StatelessWidget {
  const FormDetails(this.state, {super.key});
  final DiscussionFormState state;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final bloc = context.read<DiscussionFormBloc>();
    final draft = state.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Divider(height: 1, color: colors.border),
        const SizedBox(height: 12),
        Text(
          'GD details',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: draft.name,
          maxLength: 120,
          decoration: formFieldDecoration(context, 'What’s your GD about?'),
          onChanged: (value) => bloc.add(FormNameChanged(value)),
        ),
        TextFormField(
          initialValue: draft.topic,
          maxLength: 280,
          maxLines: 3,
          decoration: formFieldDecoration(context, 'Add a few details'),
          onChanged: (value) => bloc.add(FormTopicChanged(value)),
        ),
        if (state.showsIndustry)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: DiscussionChoice(
              title: 'Industry',
              fieldDecoration: formFieldDecoration(context, 'Industry'),
              options: {'': 'All industries', ...state.industries},
              value: draft.industryId ?? '',
              onChanged: (value) =>
                  bloc.add(FormIndustrySelected(value.isEmpty ? null : value)),
            ),
          ),
        Card(
          elevation: 0,
          color: colors.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          child: Column(
            children: [
              SwitchListTile(
                visualDensity: VisualDensity.compact,
                secondary: const Icon(Icons.chat_bubble_outline_rounded),
                title: const Text('Allow chat'),
                value: draft.allowChat,
                onChanged: (value) => bloc.add(FormChatToggled(value)),
              ),
              SwitchListTile(
                visualDensity: VisualDensity.compact,
                secondary: const Icon(Icons.front_hand_outlined),
                title: const Text('Allow raised hands'),
                value: draft.allowRaisedHands,
                onChanged: (value) => bloc.add(FormHandsToggled(value)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
