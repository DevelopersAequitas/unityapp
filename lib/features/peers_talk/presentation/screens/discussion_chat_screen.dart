import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../bloc/discussion_chat_bloc.dart';
import '../bloc/discussion_chat_event.dart';
import '../bloc/discussion_chat_state.dart';
import '../widgets/chat/chat_composer.dart';
import '../widgets/chat/chat_list.dart';

class DiscussionChatScreen extends StatelessWidget {
  const DiscussionChatScreen({super.key});

  static Route<void> route(DiscussionChatBloc Function() createBloc) =>
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => createBloc()..add(const ChatStarted()),
          child: const DiscussionChatScreen(),
        ),
      );

  /// Hides the app bar when the keyboard leaves almost no room.
  static bool _isCramped(BuildContext context) =>
      MediaQuery.sizeOf(context).height -
          MediaQuery.viewInsetsOf(context).bottom -
          MediaQuery.paddingOf(context).vertical <
      160;

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<DiscussionChatBloc, DiscussionChatState>(
        listener: (context, state) {
          if (state.outcome case ChatProblem(:final message)) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }
        },
        builder: (context, state) => Scaffold(
          appBar: _isCramped(context)
              ? null
              : const AppCommonBar(title: 'GD chat', showBack: true),
          body: SafeArea(
            child: state.access.isAvailable
                ? Column(
                    children: [
                      Expanded(child: ChatList(state)),
                      ChatComposer(state),
                    ],
                  )
                : const Center(child: Text('GD chat isn’t available.')),
          ),
        ),
      );
}
