import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../peers/domain/entities/peer_entity.dart';
import '../../../../peers/presentation/widgets/peer_card.dart';
import '../../bloc/discussion_history_bloc.dart';
import '../../bloc/discussion_history_event.dart';

class AttendeeCard extends StatefulWidget {
  const AttendeeCard(this.attendee, {super.key});
  final PeerEntity attendee;
  @override
  State<AttendeeCard> createState() => _AttendeeCardState();
}

class _AttendeeCardState extends State<AttendeeCard> {
  // Requested as each card scrolls into view, not for the whole list at once.
  @override
  void initState() {
    super.initState();
    context.read<DiscussionHistoryBloc>().add(
      HistoryAttendeeRequested(widget.attendee),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.attendee.id;
    final (peer, loading) = context.select(
      (DiscussionHistoryBloc bloc) => (
        bloc.state.attendees[id] ?? widget.attendee,
        bloc.state.loadingAttendeeIds.contains(id),
      ),
    );
    return AnimatedOpacity(
      opacity: loading ? .6 : 1,
      duration: const Duration(milliseconds: 200),
      child: PeerCard(
        peer: peer,
        showActions: false,
        onBookmark: () {},
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        onTap: id.isEmpty
            ? null
            : () =>
                  Navigator.pushNamed(context, '/peer-profile', arguments: id),
      ),
    );
  }
}
