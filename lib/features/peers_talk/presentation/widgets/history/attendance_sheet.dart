import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../peers/domain/entities/peer_entity.dart';
import '../../bloc/discussion_history_bloc.dart';
import '../../discussion_sheet.dart';
import 'attendee_card.dart';

Future<void> showAttendanceSheet(
  BuildContext context,
  List<PeerEntity> attendees,
) {
  final bloc = context.read<DiscussionHistoryBloc>();
  return discussionSheet<void>(
    context: context,
    builder: (context) => BlocProvider.value(
      value: bloc,
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: attendees.length + 1,
        itemBuilder: (context, index) => index == 0
            ? ListTile(
                title: Text(
                  'Who joined (${attendees.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              )
            : AttendeeCard(
                attendees[index - 1],
                key: ValueKey(attendees[index - 1].id),
              ),
      ),
    ),
  );
}
