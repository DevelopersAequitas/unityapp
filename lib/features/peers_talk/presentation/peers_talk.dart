import '../../peers/domain/entities/peer_entity.dart';
import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'discussion_action_style.dart';
import 'widgets/discussion_choice_chip.dart';
import 'widgets/status_dot.dart';
import 'bloc/raised_hands_bloc.dart';
import 'bloc/raised_hands_event.dart';
import 'discussion_sheet.dart';
import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_common_bar.dart';
import '../../../core/services/deep_link_service.dart';
import '../talk_session.dart';
import '../talk_api.dart';
import 'live_rooms.dart';

part 'preview/floating_dock.dart';
part 'preview/entry.dart';
part 'preview/entry_banner.dart';
part 'preview/dock.dart';
part 'preview/dock_restore.dart';
part 'preview/dock_info.dart';
part 'preview/talk_wave.dart';
part 'preview/home.dart';
part 'preview/home_filters.dart';
part 'preview/home_card.dart';
part 'preview/home_card_header.dart';
part 'preview/model.dart';
part 'preview/state.dart';
part 'preview/face.dart';
part 'preview/stage.dart';
part 'preview/stage_menu.dart';
part 'preview/stage_profile.dart';
part 'preview/stage_chat.dart';
part 'preview/stage_options.dart';
part 'preview/stage_peer.dart';
part 'preview/stage_content.dart';
part 'preview/stage_bar.dart';
part 'preview/stage_tools.dart';
part 'preview/host.dart';
part 'preview/host_scope.dart';
part 'preview/host_invites.dart';
part 'preview/host_submit.dart';

/// Owns the in-memory conversation independently of the route that opened it.
class PeersTalkSession extends StatefulWidget {
  const PeersTalkSession({
    super.key,
    required this.navigator,
    required this.child,
    this.signOut,
    this.live = false,
    this.createRoomsBlocs,
    this.searchPeers,
    this.sendInviteMessage,
    this.createHistoryBloc,
    this.ownIndustryId,
    this.ownIndustryName,
    this.createRaisedHandsBloc,
  }) : assert(
         !live ||
             createRaisedHandsBloc != null &&
                 createHistoryBloc != null &&
                 createRoomsBlocs != null,
       );
  final bool live;
  final CreateRoomsBlocs? createRoomsBlocs;
  final Future<List<PeerEntity>> Function(String)? searchPeers;
  final Future<void> Function(String, String)? sendInviteMessage;
  final CreateHistoryBloc? createHistoryBloc;
  final String? ownIndustryId;
  final String? ownIndustryName;
  final RaisedHandsBloc Function(TalkSession session)? createRaisedHandsBloc;
  final GlobalKey<NavigatorState> navigator;
  final Widget child;
  final Stream<void>? signOut;

  @override
  State<PeersTalkSession> createState() => _SessionState();
}

class _SessionState extends State<PeersTalkSession> {
  final model = _Preview();
  late final live = widget.live
      ? TalkSession(
          TalkApi(),
          peerSearch: widget.searchPeers,
          sendInviteMessage: widget.sendInviteMessage,
        )
      : null;
  late final raisedHands = live != null
      ? widget.createRaisedHandsBloc?.call(live!)
      : null;
  RaisedHandsBloc? get hands => raisedHands;
  StreamSubscription<void>? logout;

  @override
  void initState() {
    super.initState();
    raisedHands?.add(const RaisedHandsStarted());
    DeepLinkService.instance.onPeersTalkLink = _openPeersTalkLink;
    logout = widget.signOut?.listen((_) {
      position.value = null;
      live?.leave(remote: true);
      model.reset();
    });
  }

  void _openPeersTalkLink({String? roomId, String? chapterId}) {
    final session = live;
    if (session == null || !mounted) return;
    widget.navigator.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => LiveRooms(
          session,
          createRoomsBlocs: widget.createRoomsBlocs!,
          createHistoryBloc: widget.createHistoryBloc,
          ownIndustryId: widget.ownIndustryId,
          ownIndustryName: widget.ownIndustryName,
          handsBloc: raisedHands!,
          initialRoomId: roomId,
          initialChapterId: chapterId,
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (DeepLinkService.instance.onPeersTalkLink == _openPeersTalkLink) {
      DeepLinkService.instance.onPeersTalkLink = null;
    }
    logout?.cancel();
    raisedHands?.close();
    live?.dispose();
    position.dispose();
    model.dispose();
    super.dispose();
  }

  final position = ValueNotifier<Offset?>(null);
  @override
  Widget build(BuildContext context) =>
      Stack(fit: StackFit.expand, children: [widget.child, floatingDock()]);
}
