import 'discussion_action_bloc.dart';
import 'discussion_creation_bloc.dart';
import 'discussion_form_bloc.dart';
import 'discussion_rooms_bloc.dart';
import 'peer_search_bloc.dart';

/// The blocs behind the room list. They share one set of repositories.
class DiscussionRoomsBlocs {
  const DiscussionRoomsBlocs({
    required this.rooms,
    required this.actions,
    required this.creation,
    required this.createForm,
    required this.createSearch,
  });
  final DiscussionRoomsBloc rooms;
  final DiscussionActionBloc actions;
  final DiscussionCreationBloc creation;

  /// A new pair is made each time the form opens. The form closes them.
  final DiscussionFormBloc Function(DiscussionFormSeed seed) createForm;
  final PeerSearchBloc Function() createSearch;

  void close() {
    rooms.close();
    actions.close();
    creation.close();
  }
}
