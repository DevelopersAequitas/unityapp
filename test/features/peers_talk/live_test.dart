import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/peers_talk/talk_api.dart';
import 'package:unity_app/features/peers_talk/talk_audio.dart';
import 'package:unity_app/features/peers_talk/talk_session.dart';
import 'package:unity_app/features/peers_talk/presentation/live_rooms.dart';
import 'package:unity_app/features/peers_talk/presentation/widgets/global_room_card.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers_talk/data/datasources/discussion_history_data_source.dart';
import 'package:unity_app/features/peers_talk/data/repositories_impl/discussion_history_repository_impl.dart';
import 'package:unity_app/features/peers_talk/domain/usecases/get_discussion_history_use_case.dart';
import 'package:unity_app/features/peers_talk/domain/usecases/get_history_attendee_use_case.dart';
import 'package:unity_app/features/peers_talk/presentation/bloc/discussion_history_bloc.dart';
import 'package:unity_app/features/peers_talk/data/datasources/raised_hands_data_source.dart';
import 'package:unity_app/features/peers_talk/data/repositories_impl/raised_hands_repository_impl.dart';
import 'package:unity_app/features/peers_talk/domain/usecases/decide_raised_hand_use_case.dart';
import 'package:unity_app/features/peers_talk/domain/usecases/set_raised_hand_use_case.dart';
import 'package:unity_app/features/peers_talk/domain/usecases/watch_raised_hands_use_case.dart';
import 'package:unity_app/features/peers_talk/presentation/bloc/raised_hands_bloc.dart';
import 'package:unity_app/features/peers_talk/presentation/bloc/raised_hands_event.dart';
import 'package:unity_app/features/peers_talk/presentation/bloc/raised_hands_state.dart';
import 'package:unity_app/core/di/peers_talk_dependencies.dart';
import 'package:unity_app/core/services/rtc_ownership.dart';

Json grant() => {
  'session_id': 'sid',
  'app_id': 'test',
  'channel_name': 'audio1',
  'rtc_uid': 91,
  'token': 'test-only',
  'role': 'listener',
  'can_publish_audio': false,
  'expires_at': DateTime.now()
      .toUtc()
      .add(const Duration(hours: 1))
      .toIso8601String(),
  'renew_after': DateTime.now()
      .toUtc()
      .add(const Duration(minutes: 50))
      .toIso8601String(),
};
const room = {
  'id': 'room_global',
  'name': 'Global Room',
  'session_id': 'sid',
  'is_global': true,
  'allow_chat': true,
  'status': 'live',
  'allowed_actions': ['join'],
};

Json _message(String id, String text, DateTime at) => {
  'id': id,
  'user_id': 'peer2',
  'content': text,
  'created_at': at.toUtc().toIso8601String(),
  'user': {'id': 'peer2', 'display_name': 'Alex'},
};

class Api extends TalkApi {
  Json globalRoom = room;
  Json sessionFields = {};
  Json? invited;
  String industryId = '12345678-1234-1234-1234-123456789abc';
  Json? created;
  final requests = <String>[];
  final queries = <Json>[];
  bool removed = false, speaker = false, listenerCanSpeak = false;
  String? handStatus;
  bool rejectDecision = false;

  /// Whether this is the only Peer in Open Mic.
  bool? alone;

  /// How many other Peers are in Open Mic. Only the eighth has their mic on.
  int crowd = 0;
  List<Json> messages = [];
  @override
  Future<Json> request(
    String path, {
    String method = 'GET',
    Json? query,
    Json? body,
  }) async {
    requests.add('$method $path');
    if (path == 'rooms/new-room/invitations') {
      invited = body;
      return {'invited_count': 2};
    }
    queries.add(query ?? {});
    if (rejectDecision && path.startsWith('sessions/sid/hands/')) {
      throw const TalkError('Please retry.');
    }
    if (path == 'highlights') return {'global_room': globalRoom};
    if (path == 'history') {
      return {
        'sessions': [
          for (final creator in [true, false])
            {
              'room_name': creator ? 'Hosted discussion' : 'Visited discussion',
              'is_creator': creator,
              'attendees_count': creator ? 1 : 0,
              'attendees': [
                if (creator)
                  {'id': 'peer2', 'display_name': 'Alex', 'city': 'Ahmedabad'},
              ],
            },
          {
            'room_name': 'Solo',
            'is_creator': true,
            'attendees_count': 0,
            'attendees': [],
          },
        ],
      };
    }
    if (path == 'rooms' && method == 'POST') {
      created = body;
      return {...?body, 'id': 'new-room'};
    }
    if (path == 'rooms/new-room/start') {
      return {...grant(), 'role': 'host', 'can_publish_audio': true};
    }
    if (path == 'my-rooms') {
      return {
        'hosted': [
          for (final status in ['live', 'scheduled', 'idle', 'ended'])
            {'id': status, 'name': 'Room $status', 'status': status},
        ],
        'saved': [
          {'id': 'saved', 'name': 'Saved room', 'status': 'live'},
        ],
      };
    }
    if (path == 'rooms') {
      return {
        'items': [],
        'current_user_industry': {'id': industryId},
      };
    }
    if (path == 'rooms/room_global') return globalRoom;
    final ready = {
      if (alone case final alone?) ...{
        'agora_ready': !alone,
        if (alone) 'token': null,
      },
    };
    if (path == 'sessions/sid/join') return {...grant(), ...ready};
    if (path == 'sessions/sid/token') {
      return {
        ...grant(),
        ...ready,
        'role': speaker ? 'speaker' : 'listener',
        'can_publish_audio': speaker || listenerCanSpeak,
      };
    }
    if (path == 'sessions/sid') {
      if (removed) {
        throw const TalkError('Removed', code: 'PARTICIPANT_REMOVED');
      }
      return {
        'status': 'live',
        'listener_count': crowd > 0 ? crowd : 1,
        if (alone case final alone?) 'agora_ready': !alone,
        ...sessionFields,
        if (created?['duration_minutes'] != null)
          'ends_at': DateTime.now()
              .toUtc()
              .add(const Duration(minutes: 4))
              .toIso8601String(),
        if (handStatus != null) 'my_hand_request': {'status': handStatus},
        'my_participant': {
          'role': requests.contains('POST rooms/new-room/start')
              ? 'host'
              : speaker
              ? 'speaker'
              : 'listener',
          'user_id': 'peer1',
          'can_publish_audio':
              requests.contains('POST rooms/new-room/start') ||
              speaker ||
              listenerCanSpeak,
        },
      };
    }
    if (path == 'sessions/sid/messages') return {'items': messages};
    if (path == 'sessions/sid/participants') {
      final page = query?['page'] as int? ?? 1;
      return {
        'listeners': [
          for (var i = (page - 1) * 30; i < crowd && i < page * 30; i++)
            {
              'user_id': 'p$i',
              'rtc_uid': 1000 + i,
              'role': 'listener',
              'is_muted': i != 7,
              'can_publish_audio': true,
              'user': {'id': 'p$i', 'display_name': 'Peer $i'},
            },
        ],
        'pagination': {'last_page': (crowd / 30).ceil().clamp(1, 100)},
      };
    }
    return {};
  }
}

class Audio extends TalkAudio {
  bool open = false, enabled = false;
  int prompts = 0;
  @override
  Future<void> connect(
    TalkGrant g, {
    required void Function() renew,
    required void Function(String) state,
    required void Function(int) speaking,
  }) async {
    open = true;
  }

  @override
  Future<void> close() async {
    open = false;
    enabled = false;
    RtcOwnership.release(this);
  }

  @override
  Future<bool> permission() async {
    prompts++;
    return true;
  }

  @override
  Future<void> microphone(bool value) async {
    enabled = value;
  }

  @override
  Future<void> applyGrant(TalkGrant grant, {required bool publish}) async {}
}

final _raisedHandsBlocs = <RaisedHandsBloc>[];

RaisedHandsBloc testRaisedHandsBloc(TalkSession session) {
  final repository = RaisedHandsRepositoryImpl(
    TalkSessionRaisedHandsDataSource(session),
  );
  final bloc = RaisedHandsBloc(
    watchRaisedHands: WatchRaisedHandsUseCase(repository),
    setRaisedHand: SetRaisedHandUseCase(repository),
    decideRaisedHand: DecideRaisedHandUseCase(repository),
  );
  _raisedHandsBlocs.add(bloc);
  return bloc;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() async {
    await Future.wait(_raisedHandsBlocs.map((bloc) => bloc.close()));
    _raisedHandsBlocs.clear();
  });
  test('raised-hands BLoC exposes a typed shared hand snapshot', () async {
    final api = Api()
      ..sessionFields = {
        'raised_hand_user_ids': ['peer2'],
      };
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    final bloc = testRaisedHandsBloc(talk);
    bloc.add(const RaisedHandsStarted());
    await talk.enter({...room, 'id': 'industry-room', 'is_global': false});
    final state = await bloc.stream.firstWhere(
      (state) => state.snapshot.raisedUserIds.contains('peer2'),
    );
    expect(state.snapshot.raisedUserIds, contains('peer2'));
    expect(state.status, RaisedHandsStatus.success);
  });
  test(
    'scheduled messages use selected roles and confirmed private IDs',
    () async {
      final sent = <String, String>{};
      final talk = TalkSession(
        Api(),
        sendInviteMessage: (id, text) async {
          sent[id] = text;
        },
      );
      addTearDown(talk.dispose);
      await talk.messageInvitees({
        'id': 'abc',
        'name': 'Local brands',
        'starts_at': '2027-01-10T12:00:00Z',
        'preassigned_speaker_ids': ['a'],
        'preassigned_moderator_ids': ['b'],
      }, live: false);
      expect(sent['a'], contains('as a speaker'));
      expect(sent['b'], contains('as a moderator'));
      expect(sent['a'], contains('2027-01-10 12:00 UTC'));
      expect(
        TalkSession.confirmedInvites(
          {
            'invited_user_ids': ['a', 'other'],
          },
          ['a', 'b'],
        ),
        {'a'},
      );
    },
  );
  testWidgets('private host invites new peers without leaving audio', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    addTearDown(tester.view.reset);
    final api = Api();
    final audio = Audio();
    final sent = <String, String>{};
    final talk = TalkSession(
      api,
      sendInviteMessage: (id, text) async {
        sent[id] = text;
      },
      audio: audio,
      peerSearch: (_) async => [
        for (final id in ['peer1', 'old', 'new1', 'new2'])
          PeerEntity(id: id, displayName: id),
      ],
    );
    addTearDown(talk.dispose);
    await talk.enter({
      'id': 'new-room',
      'scope': 'private',
      'name': 'Private',
    }, start: true);
    talk.invitedPeers.add('old');
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const SizedBox()),
    );
    openLiveRoom(key.currentState!, talk, testRaisedHandsBloc(talk));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Peers'));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNWidgets(2));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 182);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Invite (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invite (2)'));
    await tester.pumpAndSettle();
    expect(api.invited?['user_ids'], ['new1', 'new2']);
    expect(sent.keys, unorderedEquals(['new1', 'new2']));
    expect(sent['new1'], contains('peersunity://peers-talk/room/new-room'));
    expect(audio.open, isTrue);
    expect(talk.invitedPeers, containsAll(['new1', 'new2']));
    await talk.leave();
  });
  for (final size in [
    const Size(320, 640),
    const Size(568, 320),
    const Size(320, 568),
    const Size(640, 360),
    const Size(800, 1024),
  ]) {
    testWidgets('rooms and join controls clear navigation bars on $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      final bars = size.width > size.height
          ? const FakeViewPadding(right: 48)
          : const FakeViewPadding(bottom: 48, right: 12);
      tester.view.viewPadding = bars;
      tester.view.padding = bars;
      addTearDown(tester.view.reset);
      final talk = TalkSession(Api(), audio: Audio());
      addTearDown(talk.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              textScaler: TextScaler.linear(size.height == 640 ? 2 : 1.3),
            ),
            child: child!,
          ),
          home: LiveRooms(
            talk,
            handsBloc: testRaisedHandsBloc(talk),
            createRoomsBlocs: createDiscussionRoomsBlocs,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> check(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(target).dy,
          lessThanOrEqualTo(size.height - bars.bottom),
        );
        expect(
          tester.getBottomRight(target).dx,
          lessThanOrEqualTo(size.width - bars.right),
        );
        expect(tester.takeException(), isNull);
      }

      await check('Start a GD');
      await tester.tap(find.text('Start a GD'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Go live'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await check('Go live');
      await check('How long?');
      await tester.tap(find.text('How long?'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Custom duration'),
        120,
        scrollable: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await check('Custom duration');
      await tester.tap(find.text('Custom duration'));
      await tester.pumpAndSettle();
      await check('Set duration');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Mic'));
      await tester.pumpAndSettle();
      await check('Join GD');
      await tester.tap(find.text('Join GD'));
      await tester.pumpAndSettle();
      await check('Raise hand');
      await check('Leave');
      await tester.tap(find.byTooltip('GD chat'));
      await tester.pumpAndSettle();
      await check('Write a message');
      final keyboard = size.height < 400 ? 190.0 : 255.0;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      tester.view.padding = FakeViewPadding(right: bars.right);
      await tester.enterText(find.byType(TextField), 'One\nTwo\nThree');
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byTooltip('Send')).dy,
        lessThanOrEqualTo(size.height - keyboard),
      );
      expect(tester.takeException(), isNull);
      await talk.leave();
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('history shows attendance only for rooms I created', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    final talk = TalkSession(Api(), audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
          createHistoryBloc: (session) {
            final repository = DiscussionHistoryRepositoryImpl(
              RemoteDiscussionHistoryDataSource(session.api),
              searchPeers: (name) async => const [
                PeerEntity(
                  id: 'another',
                  displayName: 'Alex',
                  city: 'Wrong city',
                ),
                PeerEntity(
                  id: 'peer2',
                  displayName: 'Alex',
                  city: 'Mumbai',
                  companyName: 'Example Company',
                ),
              ],
            );
            return DiscussionHistoryBloc(
              getHistory: GetDiscussionHistoryUseCase(repository),
              getAttendee: GetHistoryAttendeeUseCase(repository),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsNothing);
    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    expect(find.text('1 Peer joined'), findsOneWidget);
    expect(find.text('No other Peers joined'), findsOneWidget);
    expect(find.text('Visited discussion'), findsOneWidget);
    await tester.tap(find.text('1 Peer joined'));
    await tester.pumpAndSettle();
    expect(find.text('ALEX'), findsOneWidget);
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.textContaining('Example Company'), findsOneWidget);
  });

  testWidgets('Group Discussion creation explains the selected access rule', (
    tester,
  ) async {
    final talk = TalkSession(
      Api(),
      audio: Audio(),
      peerSearch: (_) async => const [],
    );
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a GD'));
    await tester.pumpAndSettle();
    expect(find.text('Bring Peers together'), findsNothing);
    expect(find.text('Who can join?'), findsOneWidget);
    expect(find.text('Circle'), findsNothing);
    expect(find.text('All Peers'), findsOneWidget);
    expect(find.text('Invite only'), findsOneWidget);
    expect(find.textContaining('without an invitation'), findsOneWidget);
    await tester.tap(find.text('Invite only'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Only Peers you invite'), findsOneWidget);
    expect(find.text('Invite Peers'), findsOneWidget);
    await tester.tap(find.text('All Peers'));
    await tester.pumpAndSettle();
    expect(find.text('Choose speakers and moderators'), findsOneWidget);
  });

  testWidgets('creating an immediate room starts it once and opens the stage', (
    tester,
  ) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a GD'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Business ideas');
    await tester.pumpAndSettle();
    final start = find.text('Go live');
    final picker = find.text('How long?');
    await tester.dragUntilVisible(
      picker,
      find.byType(ListView).first,
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(find.text('No time limit'), findsOneWidget);
    expect(find.text('500'), findsNothing);
    expect(find.text('12'), findsNothing);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 hour'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      start,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(api.created!.containsKey('max_participants'), isFalse);
    expect(api.created!.containsKey('max_speakers'), isFalse);
    expect(
      api.requests.where((r) => r == 'POST rooms/new-room/start'),
      hasLength(1),
    );
    expect(find.text('END'), findsNothing);
    expect(find.byTooltip('Minimize'), findsNothing);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Leave GD'), findsOneWidget);
    await tester.tap(find.text('End GD for everyone'));
    await tester.pumpAndSettle();
    expect(find.text('End this GD for everyone?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(api.created?['duration_minutes'], 60);
    expect(find.textContaining('Ending soon'), findsOneWidget);
    await talk.leave();
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('listeners see raised hands but cannot decide them', (
    tester,
  ) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await talk.enter(room);
    talk.snapshot['pending_hands'] = [
      {'id': 'h1', 'user_id': 'peer2'},
    ];
    expect(talk.handRaised({'user_id': 'peer2'}), isTrue);
    await talk.act('hands/h1/approve');
    await talk.act('hands/h1/decline');
    expect(api.requests.where((r) => r.contains('/hands/')), isEmpty);
    await talk.leave();
  });
  testWidgets('listeners cannot withdraw a raised hand request', (
    tester,
  ) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await talk.enter(room);
    await talk.act('hands');
    expect(talk.raised, isTrue);
    await talk.act('hands', delete: true);
    expect(talk.raised, isTrue);
    expect(
      api.requests.where((request) => request == 'DELETE sessions/sid/hands'),
      isEmpty,
    );
    await talk.leave();
  });
  testWidgets('approval keeps the listener off stage alongside real speakers', (
    tester,
  ) async {
    final talk = TalkSession(Api(), audio: Audio());
    addTearDown(talk.dispose);
    await talk.enter({
      'id': 'new-room',
      'name': 'Test',
      'scope': 'public',
    }, start: true);
    talk.snapshot['pending_hands'] = [
      {'id': 'h1', 'user_id': 'peer2'},
    ];
    await talk.act('hands/h1/approve');
    await tester.pump();
    talk.snapshot['stage'] = [
      {'user_id': 'peer2', 'role': 'speaker', 'can_publish_audio': true},
      {'user_id': 'peer3', 'role': 'speaker'},
    ];
    expect(talk.stage.single['user_id'], 'peer3');
    expect(talk.audience.single['role'], 'listener');
    expect(talk.audience.single['can_publish_audio'], isTrue);
    expect(talk.handRaised(talk.audience.single), isFalse);
    await talk.leave();
  });
  testWidgets('an observer sees the hand, then a listening peer with audio', (
    tester,
  ) async {
    final api = Api()
      ..sessionFields = {
        'raised_hand_user_ids': ['peer2'],
      };
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await talk.enter({...room, 'id': 'other', 'is_global': false});
    await tester.pump();
    expect(talk.handRaised({'user_id': 'peer2'}), isTrue);
    api.sessionFields = {
      'raised_hand_user_ids': [],
      'stage': [
        {'user_id': 'peer2', 'role': 'speaker', 'can_publish_audio': true},
      ],
    };
    await talk.sync();
    expect(talk.stage, isEmpty);
    expect(talk.handRaised(talk.audience.single), isFalse);
    expect(talk.audience.single['can_publish_audio'], isTrue);
    await talk.leave();
  });
  testWidgets('hand decisions hide immediately and roll back on failure', (
    tester,
  ) async {
    final api = Api()..rejectDecision = true;
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await talk.enter({
      'id': 'new-room',
      'name': 'Test',
      'scope': 'public',
    }, start: true);
    talk.snapshot['pending_hands'] = [
      {'id': 'h1'},
      {'id': 'h2'},
    ];
    final first = talk.act('hands/h1/approve');
    expect(talk.pendingHands.single['id'], 'h2');
    await talk.act('hands/h1/decline');
    expect(api.requests, isNot(contains('POST sessions/sid/hands/h1/decline')));
    await first;
    expect(talk.pendingHands, hasLength(2));
    api.rejectDecision = false;
    final second = talk.act('hands/h2/decline');
    expect(talk.pendingHands.single['id'], 'h1');
    await second;
    await tester.pump();
    await talk.leave();
  });
  testWidgets('the first Peer in Open Mic waits, then the audio turns on', (
    tester,
  ) async {
    final api = Api()..alone = true;
    final audio = Audio();
    final talk = TalkSession(api, audio: audio);
    addTearDown(talk.dispose);
    await talk.enter(room);
    expect(talk.waiting, isTrue);
    expect(talk.canSpeak, isFalse);
    expect(audio.open, isFalse);
    expect(talk.error, isEmpty);

    api.alone = false;
    await talk.sync();
    expect(talk.waiting, isFalse);
    expect(audio.open, isTrue);
    await talk.leave();
  });
  testWidgets('a full Open Mic loads as you scroll, with open mics first', (
    tester,
  ) async {
    final api = Api()..crowd = 95;
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join Open Mic'));
    await tester.pumpAndSettle();
    expect(talk.listeners, hasLength(30));
    expect(talk.audience.first['user_id'], 'p7');
    for (var i = 0; i < 6 && talk.hasMorePeople; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(talk.listeners, hasLength(95));
    expect(talk.hasMorePeople, isFalse);
    expect(tester.takeException(), isNull);
    await talk.leave();
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('a new chat message shows on the call and counts as unread', (
    tester,
  ) async {
    final api = Api()
      ..sessionFields = {'snapshot_version': 1}
      ..messages = [_message('old', 'Said long ago', DateTime(2020))];
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join Open Mic'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Said long ago', findRichText: true),
      findsNothing,
    );
    expect(talk.unreadMessages, 0);

    api
      ..sessionFields = {'snapshot_version': 2}
      ..messages = [_message('new', 'Hello all', DateTime.now())];
    // No live socket here, so the small check every 2 seconds finds it.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final line = find.textContaining('Hello all', findRichText: true);
    expect(line, findsOneWidget);
    expect(talk.unreadMessages, 1);

    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(find.text('Room chat'), findsOneWidget);
    expect(find.text('Write a message'), findsOneWidget);
    // The room stays in sight behind the chat.
    expect(find.text('In Open Mic'), findsOneWidget);
    expect(talk.unreadMessages, 0);
    await talk.leave();
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Open Mic keeps its idle badge on one line', (tester) async {
    for (final width in [288.0, 328.0, 720.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: const GlobalRoomCard(
                  status: 'Not started yet',
                  live: false,
                  onTap: null,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open Mic'), findsOneWidget);
      expect(find.text('Open to all Peers'), findsOneWidget);
      final badge = tester.widget<Text>(find.text('Not started yet'));
      expect(badge.maxLines, 1);
      expect(badge.softWrap, isFalse);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('live Open Mic shows a clear join action without overflow', (
    tester,
  ) async {
    for (final width in [288.0, 328.0, 720.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: const GlobalRoomCard(
                  status: 'LIVE',
                  live: true,
                  onTap: null,
                  onJoin: _noop,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join Open Mic'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      final cardTop = tester.getTopLeft(find.byType(GlobalRoomCard)).dy;
      final button = tester.getRect(find.byType(FilledButton));
      expect(button.height, greaterThanOrEqualTo(40));
      expect(button.top - cardTop, greaterThan(50));
      expect(
        button.top,
        greaterThan(tester.getBottomLeft(find.text('Open to all Peers')).dy),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('idle Open Mic details omit the host-waiting message', (
    tester,
  ) async {
    final api = Api()..globalRoom = {...room, 'status': 'idle'};
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Mic'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for the host to start.'), findsNothing);
    expect(find.text('Not started yet'), findsWidgets);
  });

  testWidgets('loads all rooms by default without a live-only filter', (
    tester,
  ) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    expect(find.byType(CircleAvatar), findsNWidgets(3));
    expect(find.text('Loading discussions…'), findsNothing);
    expect(find.text('Start a GD'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(CircleAvatar), findsNothing);
    final roomQuery = api.queries[api.requests.lastIndexOf('GET rooms')];
    expect(roomQuery.containsKey('status'), isFalse);
    expect(find.text('All'), findsOneWidget);

    void expectGlobalRoomPinned() {
      final global = find.byKey(
        const ValueKey('group-discussion-room-room_global'),
      );
      expect(global, findsOneWidget);
      expect(find.text('Share business ideas with Peers.'), findsOneWidget);
      expect(
        tester.getTopLeft(global).dy,
        lessThan(tester.getTopLeft(find.text('All')).dy),
      );
    }

    expectGlobalRoomPinned();
    expect(
      tester.getCenter(find.bySemanticsLabel('Search')).dx,
      lessThan(tester.getCenter(find.byTooltip('History')).dx),
    );
    await tester.tap(find.text('My industry'));
    await tester.pumpAndSettle();
    expect(
      api.queries[api.requests.lastIndexOf(
        'GET rooms',
      )]['industry_category_id'],
      api.industryId,
    );
    expectGlobalRoomPinned();
    await tester.tap(find.text('Live now'));
    await tester.pumpAndSettle();
    final live = api.queries[api.requests.lastIndexOf('GET rooms')];
    expect(live['status'], 'live');
    expect(live.containsKey('industry_category_id'), isFalse);
    expectGlobalRoomPinned();
    await tester.tap(find.text('My GDs'));
    await tester.pumpAndSettle();
    expect(find.text('Room live'), findsOneWidget);
    expect(find.text('Room scheduled'), findsOneWidget);
    expect(find.text('Room ended'), findsNothing);
    expect(find.text('Room idle'), findsNothing);
    expect(find.text('Saved room'), findsNothing);
    expectGlobalRoomPinned();
  });

  testWidgets('numeric industry IDs never reach UUID room filters', (
    tester,
  ) async {
    final api = Api()..industryId = '3';
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('My industry'));
    await tester.pumpAndSettle();
    expect(
      api.queries.any((q) => q.containsKey('industry_category_id')),
      isFalse,
    );
    expect(find.textContaining('isn’t linked'), findsOneWidget);
  });

  test('credentials keep room role separate from microphone permission', () {
    final g = grant();
    for (final bad in <Json>[
      {'rtc_uid': 0},
      {'app_id': ''},
      {'token': ''},
      {'session_id': 'wrong'},
      {'expires_at': '2020-01-01T00:00:00Z'},
    ]) {
      expect(
        () => TalkGrant.parse({...g, ...bad}, expected: 'sid'),
        throwsA(isA<TalkError>()),
      );
    }
    final approvedListener = TalkGrant.parse({...g, 'can_publish_audio': true});
    expect(approvedListener.role, 'listener');
    expect(approvedListener.publish, isTrue);
    expect(
      () => TalkGrant.parse(
        g,
      ).verifyRenewal(TalkGrant.parse({...g, 'rtc_uid': 4})),
      throwsA(isA<TalkError>()),
    );
  });
  testWidgets(
    'live flow joins only on explicit tap and preserves minimized attendance',
    (tester) async {
      final api = Api();
      final audio = Audio();
      final talk = TalkSession(api, audio: audio);
      addTearDown(talk.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: LiveRooms(
            talk,
            handsBloc: testRaisedHandsBloc(talk),
            createRoomsBlocs: createDiscussionRoomsBlocs,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join Open Mic'));
      await tester.pumpAndSettle();
      expect(audio.open, isTrue);
      expect(find.text('Join GD'), findsNothing);
      expect(api.requests, isNot(contains('GET rooms/room_global')));
      expect(api.requests, contains('POST sessions/sid/join'));
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
      expect(find.byKey(const ValueKey('room-title-waveform')), findsOneWidget);
      expect(find.text('In Open Mic'), findsOneWidget);
      expect(audio.open, isTrue);
      expect(audio.prompts, 0);
      await tester.tap(find.text('Raise hand'));
      await tester.pumpAndSettle();
      expect(api.requests, contains('POST sessions/sid/hands'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(talk.mini, isTrue);
      expect(audio.open, isTrue);
      await talk.leave();
      expect(api.requests, contains('POST sessions/sid/leave'));
    },
  );
  testWidgets('Upcoming is directly available as a filter', (tester) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('More'), findsNothing);
    expect(find.text('Coming up'), findsOneWidget);
    await tester.tap(find.text('Coming up'));
    await tester.pumpAndSettle();
    expect(find.text('Chapter GDs'), findsNothing);
    expect(find.text('Recommended'), findsNothing);
    expect(find.text('Coming up'), findsOneWidget);
    expect(find.text('My circles'), findsNothing);
    final query = api.queries[api.requests.lastIndexOf('GET rooms')];
    expect(query['status'], 'scheduled');
  });
  testWidgets('chapter room discovery applies the selected chapter scope', (
    tester,
  ) async {
    final api = Api();
    final talk = TalkSession(api, audio: Audio());
    addTearDown(talk.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRooms(
          talk,
          handsBloc: testRaisedHandsBloc(talk),
          createRoomsBlocs: createDiscussionRoomsBlocs,
          initialChapterId: 'chapter-7',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chapter GDs'), findsOneWidget);
    expect(
      api.queries.any(
        (query) =>
            query['scope'] == 'chapter' && query['scope_id'] == 'chapter-7',
      ),
      isTrue,
    );
  });
  testWidgets(
    'promotion requires mic consent, demotion stops publishing and removal clears session',
    (tester) async {
      final api = Api();
      final audio = Audio();
      final talk = TalkSession(api, audio: audio);
      addTearDown(talk.dispose);
      await talk.enter(room);
      expect(RtcOwnership.acquire(Object()), isFalse);
      await talk.setMic(true);
      expect(audio.prompts, 0);
      final raising = talk.act('hands');
      expect(talk.raised, isTrue);
      await raising;
      await tester.pump();
      api.handStatus = 'approved';
      api.listenerCanSpeak = true;
      await talk.sync();
      expect(talk.role, 'listener');
      expect(talk.canSpeak, isTrue);
      expect(talk.handApproved, isTrue);
      expect(talk.manages, isFalse);
      talk.dismissHandApproval();
      expect(talk.handApproved, isFalse);
      await talk.setMic(true);
      expect(audio.enabled, isTrue);
      api.listenerCanSpeak = false;
      await talk.sync();
      expect(talk.canSpeak, isFalse);
      expect(audio.enabled, isFalse);
      api.speaker = true;
      await talk.sync();
      expect(audio.enabled, isFalse);
      await talk.setMic(true);
      expect(audio.enabled, isTrue);
      api.speaker = false;
      await talk.sync();
      expect(audio.enabled, isFalse);
      api.removed = true;
      await talk.sync();
      await tester.pump();
      expect(audio.open, isFalse);
      expect(talk.room, isNull);
    },
  );
}

void _noop() {}
