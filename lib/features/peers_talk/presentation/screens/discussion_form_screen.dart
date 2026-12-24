import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../domain/entities/discussion_draft_entity.dart';
import '../bloc/discussion_form_bloc.dart';
import '../bloc/discussion_form_event.dart';
import '../bloc/discussion_form_state.dart';
import '../bloc/peer_search_bloc.dart';
import '../discussion_action_style.dart';
import '../widgets/form/form_audience.dart';
import '../widgets/form/form_details.dart';
import '../widgets/form/form_peers.dart';
import '../widgets/form/form_timing.dart';

/// Creates or edits a discussion and returns the draft.
class DiscussionFormScreen extends StatelessWidget {
  const DiscussionFormScreen({super.key});

  static Route<DiscussionDraftEntity> route({
    required DiscussionFormBloc Function() createForm,
    required PeerSearchBloc Function() createSearch,
  }) => MaterialPageRoute<DiscussionDraftEntity>(
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => createForm()),
        BlocProvider(create: (_) => createSearch()),
      ],
      child: const DiscussionFormScreen(),
    ),
  );

  void _onOutcome(BuildContext context, DiscussionFormState state) {
    switch (state.outcome) {
      case null:
        break;
      case DiscussionFormProblem(:final message):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      case DiscussionFormCompleted(:final draft):
        Navigator.pop(context, draft);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<DiscussionFormBloc, DiscussionFormState>(
        listener: _onOutcome,
        builder: (context, state) => Scaffold(
          appBar: AppCommonBar(
            title: state.isEditing ? 'Edit GD' : 'Start a Group Discussion',
            showBack: true,
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                if (!state.isEditing) FormAudience(state),
                if (state.canInvite) FormPeers(state),
                FormDetails(state),
                if (!state.isLive) FormTiming(state),
                const SizedBox(height: 16),
                FilledButton(
                  style: discussionActionStyle,
                  onPressed: state.canSubmit
                      ? () => context.read<DiscussionFormBloc>().add(
                          const FormSubmitted(),
                        )
                      : null,
                  child: Text(
                    state.isEditing
                        ? 'Save changes'
                        : state.draft.isScheduled
                        ? 'Schedule GD'
                        : 'Go live',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
