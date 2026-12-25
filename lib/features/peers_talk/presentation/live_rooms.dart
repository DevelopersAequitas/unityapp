import 'dart:async';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/di/peers_talk_dependencies.dart';
import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_common_bar.dart';
import 'package:flutter/material.dart';
import 'discussion_colors.dart';
import 'screens/discussion_form_screen.dart';
import 'screens/discussion_history_screen.dart';
import 'screens/discussion_rooms_screen.dart';
import 'confirm_discussion.dart';
import 'share_discussion.dart';
import 'widgets/room_title_waveform.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'discussion_sheet.dart';
import 'widgets/chat/chat_line.dart';
import 'widgets/chat/chat_sheet.dart';
import 'widgets/invite/invite_peers_sheet.dart';
import 'widgets/discussion_loader.dart';
import 'widgets/peer_avatar.dart';
import 'widgets/raised_hand_request_card.dart';
import 'widgets/status_dot.dart';
import 'bloc/discussion_history_bloc.dart';
import 'bloc/discussion_rooms_blocs.dart';
import 'bloc/discussion_rooms_event.dart';
import 'bloc/discussion_rooms_state.dart';
import 'bloc/raised_hands_bloc.dart';
import 'bloc/raised_hands_event.dart';
import 'bloc/raised_hands_state.dart';
import '../domain/entities/discussion_draft_entity.dart';
import '../domain/entities/discussion_room_entity.dart';
import '../domain/entities/raised_hand_entity.dart';
import '../talk_api.dart';
import '../talk_session.dart';
import '../../profile/presentation/bloc/profile_bloc.dart';
part 'live/helpers.dart';
part 'live/avatar.dart';
part 'live/own_industry.dart';
part 'live/live_stage.dart';
part 'live/stage_leaving.dart';
part 'live/stage_participant.dart';
part 'live/stage_actions.dart';
part 'live/stage_connection.dart';
part 'live/stage_notices.dart';
part 'live/stage_people.dart';
part 'live/stage_pager.dart';
part 'live/stage_controls.dart';
part 'live/stage_button.dart';
part 'live/stage_header.dart';
part 'live/stage_messages.dart';
part 'live/stage_peer.dart';
part 'live/stage_avatar.dart';

typedef CreateRoomsBlocs = DiscussionRoomsBlocs Function(TalkSession session);
typedef CreateHistoryBloc = DiscussionHistoryBloc Function(TalkSession session);

class LiveRooms extends StatefulWidget {
  const LiveRooms(
    this.talk, {
    super.key,
    this.createHistoryBloc,
    this.ownIndustryId,
    this.ownIndustryName,
    this.initialRoomId,
    this.initialChapterId,
    required this.handsBloc,
    required this.createRoomsBlocs,
  });
  final CreateRoomsBlocs createRoomsBlocs;
  final CreateHistoryBloc? createHistoryBloc;
  final String? ownIndustryId;
  final String? ownIndustryName;
  final TalkSession talk;
  final String? initialRoomId, initialChapterId;
  final RaisedHandsBloc handsBloc;
  @override
  State<LiveRooms> createState() => _LiveRoomsState();
}

/// Connects the room list to the live session and the create form.
class _LiveRoomsState extends State<LiveRooms> {
  TalkSession get talk => widget.talk;
  late final blocs = widget.createRoomsBlocs(talk);

  /// The list on screen, or under the discussion opened from it.
  static _LiveRoomsState? current;
  (String?, String?)? _shown;
  DateTime? _shownAt;

  @override
  void initState() {
    super.initState();
    current = this;
    widget.handsBloc.add(const RaisedHandsStarted());
    _start(widget);
  }

  void _start(LiveRooms screen) {
    _shown = (screen.initialRoomId, screen.initialChapterId);
    _shownAt = DateTime.now();
    blocs.rooms.add(
      DiscussionRoomsStarted(
        linkedRoomId: screen.initialRoomId,
        chapterId: screen.initialChapterId,
        profileIndustryId: screen.ownIndustryId,
      ),
    );
  }

  /// Follows a link while the list is already open. The same link arriving twice
  /// in a row, as notifications sometimes do, is followed once.
  void show(LiveRooms screen) {
    final link = (screen.initialRoomId, screen.initialChapterId);
    if (link == (null, null)) return;
    final shownAt = _shownAt;
    final isRepeat =
        link == _shown &&
        shownAt != null &&
        DateTime.now().difference(shownAt) < const Duration(seconds: 3);
    if (!isRepeat) _start(screen);
  }

  @override
  void dispose() {
    if (current == this) current = null;
    blocs.close();
    super.dispose();
  }

  Future<DiscussionDraftEntity?> openForm(
    BuildContext context,
    DiscussionRoomsState state, {
    DiscussionRoomEntity? existing,
  }) {
    final (industryId, industryName) = currentIndustry(state);
    return Navigator.push(
      context,
      DiscussionFormScreen.route(
        createForm: () => blocs.createForm((
          existing: existing,
          industries: state.industries,
          ownIndustryId: industryId,
          ownIndustryName: industryName,
        )),
        createSearch: blocs.createSearch,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final createHistory = widget.createHistoryBloc;
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: blocs.rooms),
        BlocProvider.value(value: blocs.actions),
        BlocProvider.value(value: blocs.creation),
      ],
      child: DiscussionRoomsScreen(
        openDiscussion: (context) =>
            openLiveRoom(Navigator.of(context), talk, widget.handsBloc),
        openForm: openForm,
        onHistory: createHistory == null
            ? null
            : () => Navigator.push(
                context,
                DiscussionHistoryScreen.route(() => createHistory(talk)),
              ),
      ),
    );
  }
}
