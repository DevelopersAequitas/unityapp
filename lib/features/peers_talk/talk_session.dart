import 'dart:async';
import 'package:flutter/widgets.dart';
import '../../core/constants/api_endpoints.dart';
import '../peers/domain/entities/peer_entity.dart';
import 'talk_api.dart';
import 'talk_audio.dart';
import 'talk_events.dart';

part 'session/invites.dart';
part 'session/hands.dart';
part 'session/people.dart';
part 'session/chat.dart';
part 'session/connection.dart';
part 'session/access.dart';
part 'session/microphone.dart';
part 'session/events.dart';
part 'session/sync.dart';
part 'session/actions.dart';
part 'session/leaving.dart';

class TalkSession extends ChangeNotifier with WidgetsBindingObserver {
  TalkSession(
    this.api, {
    TalkAudio? audio,
    this.peerSearch,
    this.sendInviteMessage,
  }) : audio = audio ?? TalkAudio() {
    WidgetsBinding.instance.addObserver(this);
  }
  final TalkApi api;
  final Future<List<PeerEntity>> Function(String)? peerSearch;
  final invitedPeers = <String>{};

  /// What admins allow this Peer to do with invitations.
  bool canInvite = true, canInviteFreePeers = true;

  void applyInviteRules(dynamic rules) {
    if (rules is! Json) return;
    canInvite = rules['can_invite'] != false;
    canInviteFreePeers = rules['can_invite_free_peers'] != false;
  }

  final Future<void> Function(String, String)? sendInviteMessage;

  static Set<String> confirmedInvites(Json response, List<String> requested) {
    final ids = response['invited_user_ids'];
    if (ids is List) {
      return requested.toSet().intersection(ids.whereType<String>().toSet());
    }
    return response['invited_count'].toString() == requested.length.toString()
        ? requested.toSet()
        : <String>{};
  }

  final TalkAudio audio;
  TalkGrant? _grant;
  TalkEvents? _events;
  Timer? _poll, _heartbeat, _renew, _expiry, _silence, _connectTimeout, _soon;
  int _epoch = 0;
  int _version = 0, chatVersion = 0;

  /// Each message with the time it reached this phone, newest first.
  List<(Json, DateTime)> _messages = [];
  final _seenMessages = <String>{};
  int unreadMessages = 0;
  bool _loadingChat = false, _chatOpen = false;

  /// Whether the messages said before I came have arrived, and whether some may
  /// have been missed since.
  bool _chatLoaded = false, _chatStale = false;
  Json? _realtime;
  Timer? _chatPoll;
  bool _recovering = false;
  bool get chatAllowed => room?['allow_chat'] == true;
  bool get handsAllowed => !globalRoom && room?['allow_raised_hands'] != false;
  int _micChange = 0;
  bool _publishBlocked = false;
  bool _disposed = false,
      _syncing = false,
      _refreshing = false,
      _changingMic = false,
      _dirty = false;
  bool joining = false,
      closing = false,
      mini = false,
      mic = false,
      _raised = false,
      handApproved = false;
  bool? _changingHand;
  bool get changingHand => _changingHand != null;
  bool get raised => !globalRoom && (_changingHand ?? _raised);
  Set<String> get raisedUserIds => Set.unmodifiable(_raisedIds);
  Set<String> get approvedUserIds => Set.unmodifiable(_approvedListeners);
  final _deciding = <String>{};
  int _handRevision = 0;
  String status = '', error = '';
  Json? room;
  Json snapshot = {};
  DateTime? endsAt;
  List<Json> listeners = [];

  /// False until the first list of Peers has arrived.
  bool peopleLoaded = false;
  final _people = <int, List<Json>>{};
  int _lastPage = 1, _turn = 1;
  bool _loadingMore = false;
  int? speaking;
  String? invitation;
  String get session => _grant?.session ?? '';
  String get role => _grant?.role ?? 'listener';

  /// Alone in Open Mic: inside, with the audio still off.
  bool get waiting => _grant?.waiting == true;
  static const waitingStatus = 'Waiting';
  bool _audioOpen = false;
  bool get canSpeak => !waiting && !_publishBlocked && _grant?.publish == true;
  bool get globalRoom =>
      room?['is_global'] == true || room?['id'] == 'room_global';
  bool _manager = false;
  bool get isHost {
    if (!globalRoom) return role == 'host';
    final host = snapshot['host'];
    final hostId =
        snapshot['host_user_id'] ?? (host is Json ? host['id'] : null);
    return _manager &&
        (hostId == null || hostId == snapshot['my_participant']?['user_id']);
  }

  bool get manages => isHost || (!globalRoom && role == 'moderator');
  final _raisedIds = <String>{};
  final _settledHands = <String>{};
  final _approvedListeners = <String>{};
  final _handOwners = <String, String>{};
  String get base => ApiEndpoints.peersTalkSession(session);
  String _action(String action) =>
      ApiEndpoints.peersTalkSessionAction(session, action);
  String get name =>
      globalRoom ? 'Open Mic' : room?['name']?.toString() ?? 'Group Discussion';
  int get count =>
      (snapshot['listener_count'] as int? ?? 0) +
      (snapshot['speaker_count'] as int? ?? 0);
  bool valid(int epoch) => !_disposed && epoch == _epoch;
  void emit() {
    if (!_disposed) notifyListeners();
  }

  void minimize(bool value) {
    mini = value;
    emit();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _grant != null) {
      if (!_grant!.expires.isAfter(DateTime.now())) {
        unawaited(_recover());
        return;
      }
      if (!_grant!.renew.isAfter(DateTime.now())) refresh();
      sync();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(leave());
    super.dispose();
  }
}
