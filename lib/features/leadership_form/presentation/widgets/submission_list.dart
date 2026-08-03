import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_form/presentation/bloc/leadership_form_bloc.dart';
import 'package:unity/features/leadership_form/presentation/bloc/leadership_form_state_event.dart';
import 'package:unity/features/leadership_form/presentation/widgets/submission_card.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class SubmissionList extends StatelessWidget {
  const SubmissionList({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipFormBloc, LeadershipFormState>(
      builder: (context, state) {
        if (state is LeadershipFormLoading) return const Center(child: CircularProgressIndicator());
        if (state is LeadershipFormError) {
          return ErrorStateView(
            onRetry: () => context.read<LeadershipFormBloc>().add(LoadLeadershipFormHistory()),
          );
        }
        if (state is LeadershipFormLoaded) {
          if (state.submissions.isEmpty) return const Center(child: Text('No submissions found.'));
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.submissions.length,
            itemBuilder: (context, index) => SubmissionCard(submission: state.submissions[index]),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
