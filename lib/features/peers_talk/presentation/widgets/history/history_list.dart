import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_history_bloc.dart';
import '../../bloc/discussion_history_event.dart';
import '../../bloc/discussion_history_state.dart';
import 'history_empty.dart';
import 'history_pager.dart';
import 'history_record_card.dart';

class HistoryList extends StatelessWidget {
  const HistoryList(this.state, {super.key});
  final DiscussionHistoryState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscussionHistoryBloc>();
    void load(int page) => bloc.add(DiscussionHistoryPageRequested(page));
    final error = state.errorMessage;
    return RefreshIndicator(
      onRefresh: () {
        final done = bloc.stream.firstWhere(
          (next) => !next.isLoading,
          orElse: () => bloc.state,
        );
        load(1);
        return done;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ...[
            Text(error),
            TextButton(
              onPressed: () => load(state.page),
              child: const Text('Retry'),
            ),
          ] else if (state.records.isEmpty)
            const HistoryEmpty(),
          for (final record in state.records) HistoryRecordCard(record),
          if (state.lastPage > 1)
            HistoryPager(
              page: state.page,
              lastPage: state.lastPage,
              onPageSelected: load,
            ),
        ],
      ),
    );
  }
}
