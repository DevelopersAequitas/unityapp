import '../../features/peers_talk/data/datasources/discussion_chat_data_source.dart';
import '../../features/peers_talk/data/datasources/discussion_rooms_data_source.dart';
import '../../features/peers_talk/data/datasources/live_invites_data_source.dart';
import '../../features/peers_talk/data/repositories_impl/discussion_chat_repository_impl.dart';
import '../../features/peers_talk/data/repositories_impl/discussion_highlights_repository_impl.dart';
import '../../features/peers_talk/data/repositories_impl/discussion_peers_repository_impl.dart';
import '../../features/peers_talk/data/repositories_impl/discussion_rooms_repository_impl.dart';
import '../../features/peers_talk/data/repositories_impl/discussion_session_repository_impl.dart';
import '../../features/peers_talk/data/repositories_impl/live_invites_repository_impl.dart';
import '../../features/peers_talk/domain/usecases/cancel_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/create_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/enter_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_active_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_chat_messages_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_discussion_highlights_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_discussion_industries_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_discussion_room_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_discussion_rooms_use_case.dart';
import '../../features/peers_talk/domain/usecases/get_selectable_industries_use_case.dart';
import '../../features/peers_talk/domain/usecases/invite_discussion_guests_use_case.dart';
import '../../features/peers_talk/domain/usecases/invite_live_peers_use_case.dart';
import '../../features/peers_talk/domain/usecases/message_discussion_guests_use_case.dart';
import '../../features/peers_talk/domain/usecases/message_live_peers_use_case.dart';
import '../../features/peers_talk/domain/usecases/minimize_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/react_to_chat_message_use_case.dart';
import '../../features/peers_talk/domain/usecases/search_discussion_peers_use_case.dart';
import '../../features/peers_talk/domain/usecases/send_chat_message_use_case.dart';
import '../../features/peers_talk/domain/usecases/set_discussion_reminder_use_case.dart';
import '../../features/peers_talk/domain/usecases/update_discussion_use_case.dart';
import '../../features/peers_talk/domain/usecases/watch_chat_access_use_case.dart';
import '../../features/peers_talk/domain/usecases/watch_invite_access_use_case.dart';
import '../../features/peers_talk/presentation/bloc/discussion_action_bloc.dart';
import '../../features/peers_talk/presentation/bloc/discussion_chat_bloc.dart';
import '../../features/peers_talk/presentation/bloc/discussion_creation_bloc.dart';
import '../../features/peers_talk/presentation/bloc/discussion_form_bloc.dart';
import '../../features/peers_talk/presentation/bloc/discussion_highlight_cubit.dart';
import '../../features/peers_talk/presentation/bloc/discussion_rooms_bloc.dart';
import '../../features/peers_talk/presentation/bloc/discussion_rooms_blocs.dart';
import '../../features/peers_talk/presentation/bloc/invite_peers_bloc.dart';
import '../../features/peers_talk/presentation/bloc/peer_search_bloc.dart';
import '../../features/peers_talk/talk_session.dart';

DiscussionRoomsBlocs createDiscussionRoomsBlocs(
  TalkSession session, {
  Future<Map<String, String>> Function()? loadIndustries,
}) {
  final dataSource = DiscussionRoomsDataSource(session);
  final rooms = DiscussionRoomsRepositoryImpl(
    dataSource,
    loadIndustries: loadIndustries,
  );
  final live = DiscussionSessionRepositoryImpl(session, dataSource);
  final getActive = GetActiveDiscussionUseCase(live);
  final enter = EnterDiscussionUseCase(live);
  final minimize = MinimizeDiscussionUseCase(live);
  return DiscussionRoomsBlocs(
    rooms: DiscussionRoomsBloc(
      getRooms: GetDiscussionRoomsUseCase(rooms),
      getIndustries: GetDiscussionIndustriesUseCase(rooms),
    ),
    actions: DiscussionActionBloc(
      getActive: getActive,
      getRoom: GetDiscussionRoomUseCase(rooms),
      enter: enter,
      minimize: minimize,
      setReminder: SetDiscussionReminderUseCase(rooms),
      cancel: CancelDiscussionUseCase(rooms),
      update: UpdateDiscussionUseCase(rooms),
    ),
    creation: DiscussionCreationBloc(
      getActive: getActive,
      create: CreateDiscussionUseCase(rooms),
      invite: InviteDiscussionGuestsUseCase(rooms),
      enter: enter,
      minimize: minimize,
      messageGuests: MessageDiscussionGuestsUseCase(live),
    ),
    createForm: (seed) => DiscussionFormBloc(
      seed,
      getIndustries: const GetSelectableIndustriesUseCase(),
      canInvite: session.peerSearch != null,
    ),
    createSearch: () => PeerSearchBloc(
      searchPeers: _searchPeers(session),
      debounce: const Duration(milliseconds: 250),
    ),
  );
}

/// For the card on Home.
DiscussionHighlightCubit createDiscussionHighlightCubit(TalkSession session) {
  final dataSource = DiscussionRoomsDataSource(session);
  final rooms = DiscussionRoomsRepositoryImpl(dataSource);
  final live = DiscussionSessionRepositoryImpl(session, dataSource);
  return DiscussionHighlightCubit(
    getHighlights: GetDiscussionHighlightsUseCase(
      DiscussionHighlightsRepositoryImpl(session, dataSource),
    ),
    getActive: GetActiveDiscussionUseCase(live),
    getRoom: GetDiscussionRoomUseCase(rooms),
    enter: EnterDiscussionUseCase(live),
    minimize: MinimizeDiscussionUseCase(live),
    setReminder: SetDiscussionReminderUseCase(rooms),
  );
}

SearchDiscussionPeersUseCase _searchPeers(TalkSession session) =>
    SearchDiscussionPeersUseCase(
      DiscussionPeersRepositoryImpl(
        session.peerSearch,
        canInvite: () => session.canInvite,
        canInviteFreePeers: () => session.canInviteFreePeers,
      ),
    );

/// For the Add Peers sheet in a live discussion.
InvitePeersBloc createInvitePeersBloc(TalkSession session) {
  final repository = LiveInvitesRepositoryImpl(LiveInvitesDataSource(session));
  return InvitePeersBloc(
    watchAccess: WatchInviteAccessUseCase(repository),
    invite: InviteLivePeersUseCase(repository),
    message: MessageLivePeersUseCase(repository),
  );
}

/// Lists every Peer until the host types a name.
PeerSearchBloc createInviteSearchBloc(TalkSession session) => PeerSearchBloc(
  searchPeers: _searchPeers(session),
  debounce: const Duration(milliseconds: 200),
  listsAllWhenEmpty: true,
);

/// For the chat of a live discussion.
DiscussionChatBloc createDiscussionChatBloc(TalkSession session) {
  final repository = DiscussionChatRepositoryImpl(
    DiscussionChatDataSource(session),
  );
  return DiscussionChatBloc(
    watchAccess: WatchChatAccessUseCase(repository),
    getMessages: GetChatMessagesUseCase(repository),
    send: SendChatMessageUseCase(repository),
    react: ReactToChatMessageUseCase(repository),
  );
}
