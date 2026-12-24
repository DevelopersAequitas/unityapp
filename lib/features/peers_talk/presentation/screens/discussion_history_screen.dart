import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../bloc/discussion_history_bloc.dart';
import '../bloc/discussion_history_event.dart';
import '../bloc/discussion_history_state.dart';
import '../widgets/discussion_loader.dart';
import '../widgets/history/history_list.dart';

class DiscussionHistoryScreen extends StatelessWidget {
  const DiscussionHistoryScreen({super.key});

  static Route<void> route(DiscussionHistoryBloc Function() createBloc) =>
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) =>
              createBloc()..add(const DiscussionHistoryPageRequested(1)),
          child: const DiscussionHistoryScreen(),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AppCommonBar(title: 'History', showBack: true),
    body: SafeArea(
      child: BlocBuilder<DiscussionHistoryBloc, DiscussionHistoryState>(
        builder: (context, state) => state.isLoading
            ? const DiscussionProgress('Loading history…')
            : HistoryList(state),
      ),
    ),
  );
}
