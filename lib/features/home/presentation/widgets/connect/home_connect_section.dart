import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../group_meetings/presentation/bloc/home_group_meeting_cubit.dart';
import 'home_connect.dart';
import 'home_discussion_card.dart';
import 'home_group_meeting_card.dart';

/// Group Discussion and Group Meeting, side by side and equally tall.
class HomeConnectSection extends StatefulWidget {
  final HomeConnect connect;

  const HomeConnectSection({super.key, required this.connect});

  @override
  State<HomeConnectSection> createState() => _HomeConnectSectionState();
}

class _HomeConnectSectionState extends State<HomeConnectSection>
    with WidgetsBindingObserver, RouteAware {
  /// Discussions go live and end while Home is open.
  static const Duration _pollEvery = Duration(minutes: 2);

  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.connect.loadIfOld();
    _poll = Timer.periodic(_pollEvery, (_) {
      final isOpen =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isOpen && ModalRoute.of(context)?.isCurrent == true) {
        widget.connect.discussion?.load();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) AppRouter.routeObserver.subscribe(this, route);
  }

  /// Back on Home from another page.
  @override
  void didPopNext() => widget.connect.loadIfOld();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.connect.loadIfOld();
  }

  @override
  void dispose() {
    _poll.cancel();
    AppRouter.routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discussion = widget.connect.discussion;
    return BlocProvider.value(
      value: widget.connect.meeting,
      child: BlocSelector<HomeGroupMeetingCubit, HomeGroupMeetingState, bool>(
        selector: (state) => !state.isHidden,
        builder: (context, showMeeting) {
          final cards = [
            if (discussion != null)
              BlocProvider.value(
                value: discussion,
                child: const HomeDiscussionCard(),
              ),
            if (showMeeting) const HomeGroupMeetingCard(),
          ];
          if (cards.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, card) in cards.indexed) ...[
                    if (index > 0) const SizedBox(width: 12),
                    Expanded(child: card),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
