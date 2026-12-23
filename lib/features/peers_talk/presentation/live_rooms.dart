import 'dart:async';
import 'dart:math' as math;
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_environment.dart';
import '../../../core/theme/app_color.dart';
import '../../../core/widgets/app_common_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'discussion_action_style.dart';
import 'widgets/discussion_choice_chip.dart';
import 'widgets/global_room_card.dart';
import 'widgets/room_status_badge.dart';
import 'widgets/room_title_waveform.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'discussion_sheet.dart';
import 'widgets/raised_hand_request_card.dart';
import 'bloc/raised_hands_bloc.dart';
import 'bloc/raised_hands_event.dart';
import 'bloc/raised_hands_state.dart';
import '../domain/entities/raised_hand_entity.dart';
import '../talk_api.dart';
import '../talk_session.dart';
import '../../peers/domain/entities/peer_entity.dart';
import '../../peers/presentation/widgets/peer_card.dart';
import '../../profile/presentation/bloc/profile_bloc.dart';
import '../../profile/domain/entities/profile_entity.dart';
part 'live_tools.dart';

typedef AttendeeProfile = Future<ProfileEntity> Function(String);

Widget _progress(String label) => Center(
  child: Semantics(
    label: label,
    liveRegion: true,
    child: const _DiscussionLoader(),
  ),
);

Future<void> _sharePublicRoom(Json room) async {
  final roomId = Uri.encodeComponent(segment(room['id']));
  final roomName = room['name']?.toString() ?? 'Group Discussion';
  final roomLink = '${AppEnvironment.deepLinkBaseUrl}/peers-talk/room/$roomId';
  await SharePlus.instance.share(
    ShareParams(
      subject: roomName,
      text:
          'Let’s connect and exchange ideas in "$roomName" on Peers Global.\nJoin the discussion: $roomLink',
    ),
  );
}

class _DiscussionLoader extends StatefulWidget {
  const _DiscussionLoader({this.cards = false});
  final bool cards;
  @override
  State<_DiscussionLoader> createState() => _DiscussionLoaderState();
}

class _DiscussionLoaderState extends State<_DiscussionLoader>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.cards ? 1450 : 950),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
    } else if (!pulse.isAnimating) {
      pulse.repeat();
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.cards
      ? _cards(context)
      : RepaintBoundary(
          child: ShaderMask(
            shaderCallback: (bounds) =>
                AppColor.brandGradient.createShader(bounds),
            blendMode: BlendMode.srcIn,
            child: SizedBox(
              height: 40,
              child: AnimatedBuilder(
                animation: pulse,
                builder: (_, child) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < 7; i++)
                      Container(
                        width: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height:
                            8 +
                            (28 - 7 * (i - 3).abs()) *
                                (.65 +
                                    .35 *
                                        math.cos(
                                          pulse.value * 2 * math.pi -
                                              (i - 3) * .85,
                                        )),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

  Widget _cards(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xff414958) : const Color(0xffd9dde4);
    Widget line(double width) => FractionallySizedBox(
      widthFactor: width,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    return Semantics(
      label: 'Loading discussions',
      liveRegion: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: pulse,
          builder: (_, child) {
            final x = pulse.value * 3.4 - 1.7;
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(x - .55, -.1),
                end: Alignment(x + .55, .1),
                colors: [
                  Colors.transparent,
                  dark ? Colors.white12 : Colors.white54,
                  Colors.transparent,
                ],
              ).createShader(bounds),
              child: child,
            );
          },
          child: Column(
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xff252c38)
                        : const Color(0xfff1f3f6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 21, backgroundColor: fill),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            line(.91),
                            const SizedBox(height: 10),
                            line(.62),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void openLiveRoom(
  NavigatorState nav,
  TalkSession talk,
  RaisedHandsBloc handsBloc,
) {
  if (talk.room == null) return;
  talk.minimize(false);
  nav.push(
    MaterialPageRoute<void>(builder: (_) => _LiveStage(talk, handsBloc)),
  );
}

String _message(Object e) => e is TalkError
    ? e.message
    : 'Unable to complete this action. Please retry.';
bool _allowed(Json r, String action) =>
    r['allowed_actions'] is List &&
    (r['allowed_actions'] as List).contains(action);

String _roomStatusLabel(Object? value) {
  switch (value?.toString().toLowerCase()) {
    case 'idle':
      return 'Not started yet';
    case 'live':
      return 'Live now';
    case 'scheduled':
      return 'Scheduled';
    case 'ended':
      return 'Ended';
    case 'cancelled':
      return 'Cancelled';
    default:
      final status = value?.toString().trim();
      return status == null || status.isEmpty
          ? 'Discussion'
          : status.replaceAll('_', ' ');
  }
}

String _discussionTitle(Json discussion) =>
    discussion['is_global'] == true || discussion['id'] == 'room_global'
    ? 'Open Mic'
    : discussion['name']?.toString() ?? 'Group Discussion';

class LiveRooms extends StatefulWidget {
  const LiveRooms(
    this.talk, {
    super.key,
    this.circles,
    this.connections,
    this.attendeeProfile,
    this.industries,
    this.ownIndustryId,
    this.ownIndustryName,
    this.initialRoomId,
    this.initialChapterId,
    required this.handsBloc,
  });
  final Future<Map<String, String>> Function()? industries;
  final Map<String, String> Function()? circles;
  final Future<Map<String, Json>> Function(String)? connections;
  final AttendeeProfile? attendeeProfile;
  final String? ownIndustryId;
  final String? ownIndustryName;
  final TalkSession talk;
  final String? initialRoomId, initialChapterId;
  final RaisedHandsBloc handsBloc;
  @override
  State<LiveRooms> createState() => _LiveRoomsState();
}

class _LiveRoomsState extends State<LiveRooms> {
  TalkSession get talk => widget.talk;
  TalkApi get api => talk.api;
  String filter = 'All', search = '', error = '';
  Map<String, String> industries = {};
  String? get myIndustryId =>
      (hasCurrentUserIndustry
              ? (currentUserIndustry?['id']?.toString())
              : widget.ownIndustryId)
          ?.trim();
  Future<void> selectFilter(String selection) async {
    if (selection == 'My industry' && (myIndustryId ?? '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasCurrentUserIndustry
                ? 'Your profile industry isn’t linked to discussions yet.'
                : 'Industry details are unavailable. Refresh and try again.',
          ),
        ),
      );
      return;
    }
    debounce?.cancel();
    filter = selection;
    await load();
  }

  final hosted = <String>{};
  Future<void> loadIndustries() async {
    try {
      final values = await widget.industries?.call();
      if (mounted && values != null) setState(() => industries = values);
    } catch (_) {
      /* Discovery still works without category metadata. */
    }
  }

  bool loading = true, busy = false;
  String? cursor;
  String? chapterId, pendingRoomId;
  Json? global;
  Json? currentUserIndustry;
  bool hasCurrentUserIndustry = false;
  List<Json> rooms = [];
  Timer? debounce;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    widget.handsBloc.add(const RaisedHandsStarted());
    pendingRoomId = widget.initialRoomId;
    chapterId = widget.initialChapterId;
    if (chapterId != null) filter = 'Chapter discussions';
    loadIndustries();
    load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    final version = ++generation;
    setState(() {
      loading = true;
      error = '';
      if (!more) {
        rooms = [];
        cursor = null;
      }
    });
    try {
      final category = filter == 'My industry' ? myIndustryId : null;
      if (filter == 'My industry' &&
          (category == null ||
              !RegExp(
                r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
              ).hasMatch(category))) {
        throw const TalkError(
          'Your profile industry isn’t linked to discussions yet. Check All for available discussions.',
        );
      }
      final listFuture = filter == 'My discussions'
          ? api.request('my-rooms')
          : api.rooms(
              industry: category,
              search: search,
              cursor: more ? cursor : null,
              status: filter == 'Upcoming'
                  ? 'scheduled'
                  : filter == 'Live now'
                  ? 'live'
                  : null,
              scope: switch (filter) {
                'My circles' => 'circle',
                'Chapter discussions' => 'chapter',
                _ => null,
              },
              scopeId: filter == 'Chapter discussions' ? chapterId : null,
            );
      final highlightsFuture = more
          ? Future<Json>.value(<String, dynamic>{})
          : api
                .request('highlights')
                .then<Json>(
                  (value) => value,
                  onError: (Object e, StackTrace _) {
                    // Room discovery should survive an unavailable Highlights API.
                    if (kDebugMode) {
                      debugPrint(
                        '[Group Discussion] Highlights unavailable: $e',
                      );
                    }
                    return <String, dynamic>{};
                  },
                );
      final results = await Future.wait<Json>([listFuture, highlightsFuture]);
      final list = results.first;
      final highlights = results.last;
      if (!mounted || version != generation) return;
      if (!more) {
        final industryResponse = list.containsKey('current_user_industry')
            ? list
            : highlights.containsKey('current_user_industry')
            ? highlights
            : null;
        if (industryResponse != null) {
          final value = industryResponse['current_user_industry'];
          currentUserIndustry = value is Json ? value : null;
          hasCurrentUserIndustry = true;
        }
        final globalRoom = highlights['global_room'] ?? list['global_room'];
        global = globalRoom is Json
            ? globalRoom
            : <String, dynamic>{
                'id': 'room_global',
                'name': 'Global Room',
                'topic': 'Open for all Peers',
                'scope': 'public',
                'status': 'idle',
                'is_global': true,
              };
      }
      final mine = rows(list['hosted']);
      if (filter == 'My discussions') {
        hosted
          ..clear()
          ..addAll(mine.map((r) => r['id'].toString()));
      }
      final items = filter == 'My discussions'
          ? mine.where((r) => const ['live', 'scheduled'].contains(r['status']))
          : rows(list['items']);
      final seen = rooms.map((r) => r['id']).toSet();
      for (final r in items) {
        if (r['is_global'] == true ||
            r['id'] == global?['id'] ||
            !seen.add(r['id'])) {
          continue;
        }
        if (filter == 'My discussions') {
          if (!"${r['name']} ${r['topic']}".toLowerCase().contains(
            search.toLowerCase(),
          )) {
            continue;
          }
        }
        rooms.add(r);
      }
      cursor = list['next_cursor'] as String?;
    } catch (e) {
      if (mounted && version == generation) error = _message(e);
    } finally {
      if (mounted && version == generation) {
        setState(() => loading = false);
        final roomId = pendingRoomId;
        if (!more && roomId != null) {
          pendingRoomId = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(details({'id': roomId}));
          });
        }
      }
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_message(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> joinGlobalRoom(Json summary) => run(() async {
    final id = segment(summary['id']);
    if (talk.room != null) {
      if (segment(talk.room!['id']) == id) {
        openLiveRoom(Navigator.of(context), talk, widget.handsBloc);
        return;
      }
      throw const TalkError(
        'Leave your current discussion before joining another.',
      );
    }

    if (summary['status'] != 'live') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open Mic isn’t available to join right now.'),
        ),
      );
      await load();
      return;
    }
    final sessionId = summary['session_id']?.toString().trim();
    if (sessionId == null || sessionId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open Mic is reconnecting. Try again soon.'),
        ),
      );
      await load();
      return;
    }

    await talk.enter(summary);
    if (!mounted) {
      if (talk.room != null) talk.minimize(true);
      return;
    }
    if (talk.room == null) throw TalkError(talk.error);
    openLiveRoom(Navigator.of(context), talk, widget.handsBloc);
  });

  Future<void> details(Json summary) => run(() async {
    if (talk.room != null) {
      if (talk.room!['id'] == summary['id']) {
        openLiveRoom(Navigator.of(context), talk, widget.handsBloc);
        return;
      }
      throw const TalkError(
        'Leave your current discussion before joining another.',
      );
    }
    final r = await api.details(segment(summary['id']));
    if (!mounted) return;
    final id = segment(r['id']);
    final closed = [
      'ended',
      'cancelled',
      'canceled',
    ].contains((r['status'] ?? summary['status'])?.toString().toLowerCase());
    final isHost =
        hosted.contains(id) || _allowed(r, 'start') || _allowed(r, 'end');
    final action = await discussionSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xfff2f5fa),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _discussionTitle(r),
                    style: Theme.of(c).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xff17233f),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if ((r['topic']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      r['topic'].toString(),
                      style: const TextStyle(
                        color: Color(0xff66738d),
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Chip(
                    avatar: Icon(
                      r['status'] == 'live' ? Icons.circle : Icons.schedule,
                      size: 13,
                      color: r['status'] == 'live'
                          ? const Color(0xff13845c)
                          : const Color(0xff61708d),
                    ),
                    label: Text(_roomStatusLabel(r['status'])),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Colors.white,
                    side: BorderSide.none,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!closed && r['scope']?.toString() == 'public')
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share discussion'),
                subtitle: const Text('Send a link to this discussion.'),
                onTap: () => Navigator.pop(c, 'share'),
              ),
            if (closed)
              const Text(
                'This discussion is closed. You can find past discussions in History.',
              )
            else if (r['status'] == 'live' && _allowed(r, 'join'))
              FilledButton(
                style: discussionActionStyle,
                onPressed: () => Navigator.pop(c, 'join'),
                child: Text(
                  isHost ? 'Return to discussion' : 'Join discussion',
                ),
              )
            else if (_allowed(r, 'start'))
              FilledButton(
                style: discussionActionStyle,
                onPressed: () => Navigator.pop(c, 'start'),
                child: const Text('Start discussion'),
              )
            else if (r['status'] == 'idle' &&
                r['is_global'] != true &&
                r['id'] != 'room_global')
              const Text('Waiting for a host to start the conversation.'),
            if (!closed &&
                (_allowed(r, 'reminder') || r['has_reminder'] == true))
              OutlinedButton(
                onPressed: () => Navigator.pop(c, 'reminder'),
                child: Text(
                  r['has_reminder'] == true ? 'Remove reminder' : 'Remind me',
                ),
              ),
            if (!closed &&
                (hosted.contains(id) ||
                    _allowed(r, 'edit') ||
                    _allowed(r, 'update')))
              TextButton(
                onPressed: () => Navigator.pop(c, 'edit'),
                child: const Text('Edit discussion'),
              ),
            if (!closed &&
                (_allowed(r, 'cancel') ||
                    hosted.contains(id) &&
                        r['is_global'] != true &&
                        ['idle', 'scheduled'].contains(r['status'])))
              TextButton(
                onPressed: () => Navigator.pop(c, 'cancel'),
                child: const Text('Cancel scheduled discussion'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'share') {
      await _sharePublicRoom(r);
    } else if (action == 'edit') {
      final changes = await Navigator.push<Json>(
        context,
        MaterialPageRoute(
          builder: (_) => _CreatePublic(const {}, null, industries, existing: r),
        ),
      );
      if (changes == null || !mounted) return;
      await api.request('rooms/$id', method: 'PATCH', body: changes);
    } else if (action == 'reminder') {
      await api.setReminder(id, r['has_reminder'] != true);
    } else if (action == 'cancel') {
      if (await _confirm(context, 'Cancel this discussion for everyone?')) {
        await api.post('rooms/$id/cancel');
      }
    } else {
      await talk.enter(r, start: action == 'start');
      if (action == 'start' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Discussion started. You’re live as the host.'),
          ),
        );
      }
      if (!mounted) {
        if (talk.room != null) talk.minimize(true);
        return;
      }
      if (talk.room != null) {
        openLiveRoom(Navigator.of(context), talk, widget.handsBloc);
      } else {
        throw TalkError(talk.error);
      }
    }
    if (mounted) await load();
  });
  Future<void> create() => run(() async {
    if (industries.isEmpty) await loadIndustries();
    if (!hasCurrentUserIndustry) await load();
    if (!mounted) return;
    final profile = hasCurrentUserIndustry
        ? null
        : context.read<ProfileBloc>().state.profile;
    final profileIndustryId =
        profile?.mainBusinessCategoryId?.toString() ??
        profile?.businessCategoryId?.toString() ??
        profile?.categories
            .map((category) => category.circleId)
            .where((id) => id.isNotEmpty)
            .firstOrNull ??
        widget.ownIndustryId;
    final profileIndustryName =
        profile?.mainBusinessCategory?.trim().isNotEmpty == true
        ? profile!.mainBusinessCategory!.trim()
        : profile?.businessCategory?.trim().isNotEmpty == true
        ? profile!.businessCategory!.trim()
        : profile?.businessSubCategory?.trim().isNotEmpty == true
        ? profile!.businessSubCategory!.trim()
        : profile?.businessType?.trim().isNotEmpty == true
        ? profile!.businessType!.trim()
        : profile?.industryTags.isNotEmpty == true
        ? profile!.industryTags.first.trim()
        : profile?.categories
                  .map((category) => category.level1)
                  .whereType<String>()
                  .map((name) => name.trim())
                  .where((name) => name.isNotEmpty)
                  .firstOrNull ??
              widget.ownIndustryName;
    final currentIndustryId = hasCurrentUserIndustry
        ? (currentUserIndustry == null
              ? null
              : currentUserIndustry!['id']?.toString())
        : profileIndustryId;
    final currentIndustryName = hasCurrentUserIndustry
        ? (currentUserIndustry == null
              ? null
              : currentUserIndustry!['name']?.toString())
        : profileIndustryName;
    final draft = await Navigator.push<Json>(
      context,
      MaterialPageRoute(
        builder: (_) => _CreatePublic(
          widget.circles?.call() ?? {},
          widget.connections,
          industries,
          ownIndustryId: currentIndustryId,
          ownIndustryName: currentIndustryName,
        ),
      ),
    );
    if (!mounted || draft == null) return;
    final scheduled = draft['starts_at'] != null;
    if (!scheduled && (talk.room != null || talk.joining || talk.closing)) {
      throw const TalkError(
        'Leave your current discussion before starting another.',
      );
    }
    final guests = draft.remove('_guests') as List<String>?;
    final confirmedGuests = <String>[];
    final result = await api.post('rooms', draft);
    hosted.add(result['id'].toString());
    var delivery = scheduled
        ? 'Discussion scheduled.'
        : 'You’re live as the host.';
    if (guests != null && guests.isNotEmpty) {
      try {
        final invites = await api.post(
          'rooms/${segment(result["id"])}/invitations',
          {'user_ids': guests},
        );
        confirmedGuests.addAll(TalkSession.confirmedInvites(invites, guests));
        delivery += ' Invitations sent: ${invites["invited_count"] ?? 0}.';
      } catch (_) {
        delivery += ' Invitations could not be confirmed.';
      }
    }
    if (!mounted) return;
    filter = scheduled ? 'Upcoming' : 'All';
    if (!scheduled) {
      try {
        await talk.enter({...draft, ...result}, start: true);
        if (talk.room?['id'] == result['id']) {
          talk.invitedPeers.addAll(confirmedGuests);
        }
        if (!mounted) {
          if (talk.room != null) talk.minimize(true);
          return;
        }
        if (talk.room == null) throw TalkError(talk.error);
        openLiveRoom(Navigator.of(context), talk, widget.handsBloc);
      } catch (e) {
        delivery =
            'Discussion created. ${_message(e)} Open it from All to retry.';
      }
    }
    if (scheduled || talk.room?['id'] == result['id']) {
      final failed = await talk.messageInvitees(
        {...draft, 'id': result['id']},
        live: !scheduled,
        guests: confirmedGuests,
      );
      if (failed > 0) delivery += ' Direct messages not sent: $failed.';
    }
    if (mounted) {
      unawaited(load());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(delivery)));
    }
  });
  Widget emptyRooms() {
    final (title, hint) = search.isNotEmpty
        ? ('No discussions found', 'Try a different name or clear your search.')
        : switch (filter) {
            'Live now' => (
              'No discussions are live right now',
              'Check Upcoming or start a conversation.',
            ),
            'Upcoming' => (
              'No discussions scheduled yet',
              'Check back later or schedule your own discussion.',
            ),
            'My discussions' => (
              'No live or upcoming discussions',
              'Your completed discussions are in History.',
            ),
            'My industry' => (
              'No discussions in your industry yet',
              'Start a discussion or explore all discussions.',
            ),
            'My circles' => (
              'No circle discussions yet',
              'Explore all discussions while you wait.',
            ),
            'Chapter discussions' => (
              'No chapter discussions yet',
              'Explore all discussions while you wait.',
            ),
            _ => (
              'No other discussions yet',
              'Tap Start a discussion to begin.',
            ),
          };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
      child: Column(
        children: [
          const Icon(Icons.forum_outlined, size: 32, color: Color(0xff415987)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Text(hint, textAlign: TextAlign.center),
          if (filter != 'All' && search.isEmpty)
            TextButton(
              onPressed: () => selectFilter('All'),
              child: const Text('Explore all discussions'),
            ),
        ],
      ),
    );
  }

  Widget card(Json r) {
    final globalRoom = r['is_global'] == true || r['id'] == 'room_global';
    final live = r['status'] == 'live';
    final date = DateTime.tryParse(r['starts_at']?.toString() ?? '')?.toLocal();
    final status = live
        ? 'LIVE'
        : date != null && r['status'] == 'scheduled'
        ? '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}'
        : _roomStatusLabel(r['status']);
    if (globalRoom) {
      return GlobalRoomCard(
        key: ValueKey('group-discussion-room-${r['id']}'),
        status: status,
        live: live,
        onTap: busy || live ? null : () => details(r),
        onJoin: busy || !live
            ? null
            : () => joinGlobalRoom(r),
      );
    }
    final host = r['host'];
    final colors = Theme.of(context).colorScheme;
    final ink = colors.onSurface;
    final style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: ink,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    );
    return Card(
      key: ValueKey('group-discussion-room-${r['id']}'),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: busy ? null : () => details(r),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, bounds) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        r['name']?.toString() ?? 'Group Discussion',
                        style: style.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: bounds.maxWidth * .5,
                      ),
                      child: RoomStatusBadge(
                        live ? 'LIVE' : _roomStatusLabel(r['status']),
                        live: live,
                      ),
                    ),
                  ],
                ),
              ),
              if (date != null && r['status'] == 'scheduled') ...[
                const SizedBox(height: 8),
                Text(
                  status,
                  style: style.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              if ((r['topic']?.toString() ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  r['topic'].toString(),
                  style: style,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (host is Json) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    _Avatar(host, radius: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        host['display_name']?.toString() ??
                            host['name']?.toString() ??
                            'Host',
                        style: style,
                      ),
                    ),
                    const Icon(Icons.chevron_right_outlined),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  final _searchController = TextEditingController();
  bool _searching = false;

  void _changeSearch(String value) {
    debounce?.cancel();
    search = value.trim();
    if (search.isEmpty) {
      load();
    } else {
      debounce = Timer(const Duration(milliseconds: 400), load);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppCommonBar(
      title: 'Group Discussion',
      showBack: Navigator.canPop(context),
      showSearch: true,
      searchBeforeActions: true,
      isSearching: _searching,
      searchController: _searchController,
      searchHint: 'Search discussions',
      onSearchTap: () => setState(() => _searching = true),
      onSearchChanged: _changeSearch,
      onSearchClose: () {
        _searchController.clear();
        setState(() => _searching = false);
        _changeSearch('');
      },
      actions: [
        IconButton(
          tooltip: 'History',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  _History(api, widget.attendeeProfile, widget.connections),
            ),
          ),
          icon: const Icon(Icons.history),
        ),
      ],
    ),
    body: SafeArea(
      bottom: false,
      child: Stack(
        children: [
          RefreshIndicator(
            onRefresh: load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width >= 600 ? 24 : 16,
                vertical: 8,
              ),
              children: [
                if (global != null) card(global!),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in [
                      'All',
                      'Live now',
                      'Upcoming',
                      'My discussions',
                      'My industry',
                      if (filter == 'Chapter discussions')
                        filter,
                    ])
                      DiscussionChoiceChip(
                        label: t,
                        selected: filter == t,
                        onTap: () => selectFilter(t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                ...rooms.map(card),
                if (loading) const _DiscussionLoader(cards: true),
                if (error.isNotEmpty) ...[
                  Text(error),
                  TextButton(
                    onPressed: () => load(),
                    child: const Text('Retry'),
                  ),
                ] else if (!loading && rooms.isEmpty && cursor == null)
                  emptyRooms(),
                if (cursor != null && !loading)
                  TextButton(
                    onPressed: () => load(more: true),
                    child: const Text('More discussions'),
                  ),
              ],
            ),
          ),
          if (busy && !loading && ModalRoute.isCurrentOf(context) == true)
            Positioned.fill(
              child: IgnorePointer(child: _progress('Please wait…')),
            ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton.icon(
          style: discussionActionStyle,
          onPressed: busy ? null : create,
          icon: const Icon(Icons.add),
          label: const Text('Start a discussion'),
        ),
      ),
    ),
  );
}

class _CreatePublic extends StatefulWidget {
  const _CreatePublic(
    this.circles,
    this.connections,
    this.industries, {
    this.existing,
    this.ownIndustryId,
    this.ownIndustryName,
  });
  final Map<String, String> industries;
  final Json? existing;
  final Map<String, String> circles;
  final Future<Map<String, Json>> Function(String)? connections;
  final String? ownIndustryId;
  final String? ownIndustryName;
  @override
  State<_CreatePublic> createState() => _CreatePublicState();
}

class _CreatePublicState extends State<_CreatePublic> {
  String title = '', topic = '';
  DateTime? date;
  String scope = 'public', query = '';
  final searchController = TextEditingController();
  Map<String, Json> matches = {};
  final selected = <String, Json>{};
  final assignments = <String, String>{};
  bool chat = true, hands = true;
  String? industry;
  int? minutes;
  static const durations = {
    '': 'No time limit',
    '30': '30 minutes',
    '60': '1 hour',
    '120': '2 hours',
    '1440': 'Full day (24 hours)',
  };
  String get durationLabel => minutes == null
      ? 'No time limit'
      : durations['$minutes'] ?? '$minutes minutes';

  Future<void> chooseDuration(String choice) async {
    if (choice != 'custom') {
      setState(() => minutes = int.tryParse(choice));
      return;
    }
    int? value = minutes;
    final result = await discussionSheet<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, update) {
          final valid = value != null && value! >= 5 && value! <= 4320;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: minutes?.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration in minutes',
                    helperText: 'Enter 5 to 4320 minutes (up to 72 hours)',
                  ),
                  onChanged: (s) =>
                      update(() => value = int.tryParse(s.trim())),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: discussionActionStyle,
                  onPressed: valid ? () => Navigator.pop(c, value) : null,
                  child: const Text('Set duration'),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted && result != null) setState(() => minutes = result);
  }

  Future<void> selectDuration() async {
    final options = {
      ...durations,
      if (minutes != null && !durations.containsKey('$minutes'))
        '$minutes': '$minutes minutes',
      'custom': 'Custom duration',
    };
    final choice = await discussionSheet<String>(
      context: context,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(
              'Discussion duration',
              style: Theme.of(c).textTheme.titleLarge,
            ),
          ),
          for (final option in options.entries)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(option.value),
              selected: option.key == (minutes?.toString() ?? ''),
              trailing: option.key == (minutes?.toString() ?? '')
                  ? const Icon(Icons.check_circle_outline)
                  : null,
              onTap: () => Navigator.pop(c, option.key),
            ),
        ],
      ),
    );
    if (mounted && choice != null) await chooseDuration(choice);
  }

  bool get editing => widget.existing != null;
  Map<String, String> get selectableIndustries {
    final id = widget.ownIndustryId;
    if (id != null && widget.industries.containsKey(id)) {
      return {id: widget.industries[id]!};
    }
    final name = widget.ownIndustryName?.trim().toLowerCase();
    String normalize(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (name != null && name.isNotEmpty) {
      for (final entry in widget.industries.entries) {
        if (normalize(entry.value) == normalize(name)) {
          return {entry.key: entry.value};
        }
      }
    }
    if (id != null && id.isNotEmpty) {
      return {
        id: widget.ownIndustryName?.trim().isNotEmpty == true
            ? widget.ownIndustryName!.trim()
            : 'My industry',
      };
    }
    return const {};
  }

  List<MapEntry<String, Json>> get visibleMatches => matches.entries
      .where((entry) => !selected.containsKey(entry.key))
      .toList();
  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    if (r == null) return;
    title = r['name'].toString();
    topic = r['topic']?.toString() ?? '';
    chat = r['allow_chat'] != false;
    hands = r['allow_raised_hands'] != false;
    industry = r['industry_category_id']?.toString();
    date = DateTime.tryParse(r['starts_at']?.toString() ?? '')?.toLocal();
    minutes = int.tryParse(r['duration_minutes']?.toString() ?? '');
    scope = r['scope'].toString();
  }

  bool searching = false;
  String searchError = '';
  Timer? searchDebounce;
  int searchGeneration = 0;

  void onConnectionQueryChanged(String value) {
    query = value.trim();
    searchDebounce?.cancel();
    final generation = ++searchGeneration;
    if (query.isEmpty) {
      setState(() {
        matches = {};
        searching = false;
        searchError = '';
      });
      return;
    }
    setState(() {
      matches = {};
      searching = true;
      searchError = '';
    });
    searchDebounce = Timer(const Duration(milliseconds: 250), () {
      findPeers(query, generation);
    });
  }

  Future<void> findPeers(String search, [int? generation]) async {
    final requestGeneration = generation ?? ++searchGeneration;
    searchDebounce?.cancel();
    if (search.trim().isEmpty) return;
    setState(() => searching = true);
    try {
      final result = await widget.connections!(search.trim());
      if (mounted && requestGeneration == searchGeneration) {
        setState(() {
          matches = result;
          searchError = '';
        });
      }
    } catch (_) {
      if (mounted && requestGeneration == searchGeneration) {
        setState(() => searchError = 'Could not load Peers. Tap to retry.');
      }
    } finally {
      if (mounted && requestGeneration == searchGeneration) {
        setState(() => searching = false);
      }
    }
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> choosePeerRole(String id, Json peer) async {
    final role = await discussionSheet<String>(
      context: context,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: _Avatar(peer),
            title: Text(peer['display_name']?.toString() ?? 'Peer'),
            subtitle: Text(
              scope == 'private'
                  ? 'Choose how to invite this Peer.'
                  : 'Choose their discussion role.',
            ),
          ),
          for (final option in [
            if (scope == 'private')
              (
                'Listener',
                'Listener',
                'Invite them to listen.',
                Icons.headphones_outlined,
              ),
            (
              'Speaker',
              'Speaker',
              'Invite them to join the stage.',
              Icons.mic_none_outlined,
            ),
            (
              'Moderator',
              'Moderator',
              'Let them help manage the discussion.',
              Icons.shield_outlined,
            ),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Builder(
                builder: (context) {
                  final selectedRole = assignments[id] == option.$1;
                  final colors = Theme.of(context).colorScheme;
                  final shape = RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: selectedRole
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                  );
                  return Material(
                    color: selectedRole
                        ? colors.primaryContainer.withValues(alpha: 0.42)
                        : colors.surface,
                    shape: shape,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(c, option.$1),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              option.$4,
                              color: selectedRole
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.$2,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  Text(
                                    option.$3,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              selectedRole
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: selectedRole
                                  ? colors.primary
                                  : colors.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
    if (!mounted || role == null) return;
    searchDebounce?.cancel();
    searchGeneration++;
    searchController.clear();
    query = '';
    setState(() {
      matches = {};
      searching = false;
      searchError = '';
      assignments[id] = role;
      selected[id] = peer;
    });
  }

  Widget _connectionCard(String id, Json peer) {
    final role = assignments[id];
    final name = peer['display_name']?.toString() ?? 'Peer';
    final model = PeerEntity(
      id: id,
      displayName: name,
      profilePhotoUrl: peer['profile_photo_url']?.toString(),
      companyName: peer['company_name']?.toString(),
      city: peer['city']?.toString(),
      designation: peer['designation']?.toString(),
      category: peer['category']?.toString(),
      isVerified: peer['is_verified'] == true,
      isPro: peer['is_pro'] == true,
      isOnline: peer['is_online'] == true,
      connectionStatus: peer['is_connected'] == true ? 'connected' : 'none',
    );
    return Column(
      children: [
        PeerCard(
          peer: model,
          isHighlighted: role != null,
          showActions: false,
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          onBookmark: () {},
          onTap: () => choosePeerRole(id, peer),
        ),
        if (role != null)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 5),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffedf2fb),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  role,
                  style: const TextStyle(
                    color: Color(0xff263f70),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  InputDecoration _roomField(String label) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.outline),
    );
    return InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
    );
  }

  Future<void> schedule() async {
    final selectedDate = await discussionSchedule(context, date);
    if (mounted && selectedDate != null) setState(() => date = selectedDate);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppCommonBar(
      title: editing ? 'Edit discussion' : 'Create a Group Discussion',
      showBack: true,
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (!editing) ...[
            Text(
              'Who can join?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final option in {
                  'public': 'Public',
                  if (widget.connections != null) 'private': 'Private',
                }.entries)
                  DiscussionChoiceChip(
                    label: option.value,
                    selected: scope == option.key,
                    onTap: () => setState(() {
                      if (scope != option.key) {
                        assignments.clear();
                        selected.clear();
                      }
                      scope = option.key;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              switch (scope) {
                'private' =>
                  industry == null
                      ? 'Only Peers you invite can join.'
                      : 'Only invited Peers in the selected industry can join.',
                _ =>
                  industry == null
                      ? 'Any Peer can join without an invitation.'
                      : 'All Peers can see the discussion. Only Peers in the selected industry can join.',
              },
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (!editing && widget.connections != null) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
              decoration: BoxDecoration(
                color: const Color(0xfff8f9fc),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xffe7ebf2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scope == 'private'
                        ? 'Invite Peers'
                        : 'Assign speakers & moderators',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    scope == 'private'
                        ? 'Search Peers to invite to this discussion.'
                        : 'Search Peers to choose who speaks or moderates.',
                    style: const TextStyle(
                      color: Color(0xff68758d),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: searchController,
                    onChanged: onConnectionQueryChanged,
                    onSubmitted: (value) => findPeers(value),
                    decoration: InputDecoration(
                      labelText: 'Search all Peers',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Color(0xffe7ebf2)),
                      ),
                      suffixIcon: searching
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : const Icon(Icons.people_outline_rounded),
                    ),
                  ),
                ],
              ),
            ),
            if (searchError.isNotEmpty && !searching)
              TextButton.icon(
                onPressed: () => findPeers(query),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(searchError),
              ),
            if (!searching &&
                searchError.isEmpty &&
                query.isNotEmpty &&
                visibleMatches.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Row(
                  children: [
                    Icon(Icons.person_search_rounded, color: Color(0xff71809b)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No matching Peers found.',
                        style: TextStyle(color: Color(0xff68758d)),
                      ),
                    ),
                  ],
                ),
              ),
            if (visibleMatches.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.only(top: 12, bottom: 3),
                child: Text(
                  'Search results',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  primary: false,
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  physics: const ClampingScrollPhysics(),
                  itemCount: visibleMatches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 1),
                  itemBuilder: (context, index) {
                    final peer = visibleMatches[index];
                    return _connectionCard(peer.key, peer.value);
                  },
                ),
              ),
            ],
            if (selected.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                decoration: BoxDecoration(
                  color: const Color(0xfff3f6fc),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xffdfe7f4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Selected Peers',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            '${selected.length}',
                            style: const TextStyle(
                              color: Color(0xff334f82),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.builder(
                        shrinkWrap: true,
                        primary: false,
                        itemCount: selected.length,
                        itemBuilder: (context, index) {
                          final peer = selected.entries.elementAt(index);
                          return _connectionCard(peer.key, peer.value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 22),
          const Divider(height: 1, color: Color(0xffe7ebf2)),
          const SizedBox(height: 17),
          Text(
            'Discussion details',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: const Color(0xff20345d),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: title,
            maxLength: 120,
            decoration: _roomField('Discussion title'),
            onChanged: (v) => setState(() => title = v.trim()),
          ),
          TextFormField(
            initialValue: topic,
            maxLength: 280,
            maxLines: 3,
            decoration: _roomField('Topic'),
            onChanged: (v) => setState(() => topic = v.trim()),
          ),
          if (widget.industries.isNotEmpty || selectableIndustries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: DiscussionChoice(
                title: 'Industry',
                fieldDecoration: _roomField('Industry'),
                options: {'': 'All industries', ...selectableIndustries},
                value: industry ?? '',
                onChanged: (v) =>
                    setState(() => industry = v.isEmpty ? null : v),
              ),
            ),
          Card(
            elevation: 0,
            color: const Color(0xfff8f9fc),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
              side: const BorderSide(color: Color(0xffe7ebf2)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.chat_bubble_outline_rounded),
                  title: const Text('Allow chat'),
                  value: chat,
                  onChanged: (v) => setState(() => chat = v),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.front_hand_outlined),
                  title: const Text('Allow raised hands'),
                  value: hands,
                  onChanged: (v) => setState(() => hands = v),
                ),
              ],
            ),
          ),
          if (widget.existing?['status'] != 'live') ...[
            const SizedBox(height: 16),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size.fromHeight(56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              onPressed: selectDuration,
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Discussion duration',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        Text(
                          durationLabel,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
            ),
          ],
          if (!editing || widget.existing?['status'] != 'live') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      minimumSize: const Size.fromHeight(56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    onPressed: schedule,
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Schedule for later',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              Text(
                                date == null
                                    ? 'Choose date and time'
                                    : '${MaterialLocalizations.of(context).formatMediumDate(date!)} · ${TimeOfDay.fromDateTime(date!).format(context)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
                if (date != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Clear scheduled time',
                    onPressed: () => setState(() => date = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            style: discussionActionStyle,
            onPressed:
                title.length < 3 ||
                    (editing &&
                        industry != null &&
                        !selectableIndustries.containsKey(industry)) ||
                    (!editing &&
                        scope == 'private' &&
                        (selected.isEmpty || selected.length > 50)) ||
                    title.toLowerCase() == 'global room'
                ? null
                : () {
                    if (widget.existing?['status'] != 'live' &&
                        date != null &&
                        !date!.isAfter(DateTime.now())) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Choose a future time.')),
                      );
                      return;
                    }
                    Navigator.pop(context, {
                      'name': title,
                      'topic': topic,
                      'allow_chat': chat,
                      'allow_raised_hands': hands,
                      if (industry != null || editing)
                        'industry_category_id': industry,
                      if (widget.existing?['status'] != 'live' &&
                          (minutes != null ||
                              editing &&
                                  widget.existing?['duration_minutes'] != null))
                        'duration_minutes': minutes,
                      if (editing &&
                          widget.existing?['status'] != 'live' &&
                          widget.existing?['ends_at'] != null &&
                          (minutes?.toString() !=
                                  widget.existing?['duration_minutes']
                                      ?.toString() ||
                              date !=
                                  DateTime.tryParse(
                                    widget.existing?['starts_at']?.toString() ??
                                        '',
                                  )?.toLocal()))
                        'ends_at': null,
                      if (!editing) ...{
                        for (final role in ['Speaker', 'Moderator'])
                          'preassigned_${role.toLowerCase()}_ids': assignments
                              .keys
                              .where((k) => assignments[k] == role)
                              .toList(),
                        'scope': scope,
                        if (scope == 'private')
                          '_guests': selected.keys.toList(),
                      },
                      if (widget.existing?['status'] != 'live' &&
                          (date != null || editing))
                        'starts_at': date?.toUtc().toIso8601String(),
                    });
                  },
            child: Text(
              editing
                  ? 'Save changes'
                  : date != null
                  ? 'Schedule discussion'
                  : 'Create and start discussion',
            ),
          ),
        ],
      ),
    ),
  );
}

Future<bool> _confirm(BuildContext c, String title) async =>
    await discussionSheet<bool>(
      context: c,
      builder: (d) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          Text(title, style: Theme.of(d).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: discussionActionStyle,
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

class _Avatar extends StatelessWidget {
  const _Avatar(this.user, {this.radius = 21});
  final double radius;
  final Json user;
  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(user['profile_photo_url']?.toString() ?? '');
    final name = user['display_name']?.toString().trim() ?? '';
    return CircleAvatar(
      radius: radius,
      foregroundImage: url?.scheme == 'https'
          ? NetworkImage(url.toString())
          : null,
      child: Text(name.isEmpty ? '?' : name.characters.first),
    );
  }
}

class _RoomCountdown extends StatefulWidget {
  const _RoomCountdown(this.end);
  final DateTime end;
  @override
  State<_RoomCountdown> createState() => _RoomCountdownState();
}

class _RoomCountdownState extends State<_RoomCountdown> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds =
        (widget.end.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    final warning = seconds <= 300;
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = [
      if (seconds >= 3600) two(seconds ~/ 3600),
      two(seconds ~/ 60 % 60),
      two(seconds % 60),
    ].join(':');
    return Text(
      seconds <= 0
          ? 'Discussion ending…'
          : warning
          ? 'Ending soon · $clock left'
          : '$clock left',
      style: TextStyle(
        color: warning ? AppColor.primaryPink : null,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _LiveStage extends StatefulWidget {
  const _LiveStage(this.talk, this.handsBloc);
  final TalkSession talk;
  final RaisedHandsBloc handsBloc;
  @override
  State<_LiveStage> createState() => _LiveStageState();
}

class _LiveStageState extends State<_LiveStage> {
  TalkSession get t => widget.talk;
  late final String session;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    session = t.session;
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy || session != t.session) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_message(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> leaveRoom() async {
    if (t.isHost) {
      final choice = await discussionSheet<String>(
        context: context,
        builder: (sheet) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Leave discussion'),
              onTap: () => Navigator.pop(sheet, 'leave'),
            ),
            ListTile(
              textColor: AppColor.primaryPink,
              iconColor: AppColor.primaryPink,
              leading: const Icon(Icons.call_end_rounded),
              title: const Text('End discussion for everyone'),
              onTap: () => Navigator.pop(sheet, 'end'),
            ),
          ],
        ),
      );
      if (!mounted || session != t.session || choice == null) return;
      if (choice == 'end') {
        if (t.isHost &&
            await _confirm(context, 'End this discussion for everyone?') &&
            mounted &&
            session == t.session &&
            t.isHost) {
          await t.act('end');
          if (mounted && session != t.session) {
            Navigator.pop(context);
          }
        }
        return;
      }
    }
    unawaited(t.leave());
    Navigator.pop(context);
  }

  Future<void> participant(Json p) async {
    final user = p['user'] as Json;
    final id = segment(p['user_id']);
    final own = p['user_id'] == t.snapshot['my_participant']?['user_id'];
    final host = t.isHost;
    final manage =
        !own &&
        t.manages &&
        p['role'] != 'host' &&
        (host || p['role'] != 'moderator');
    final action = await discussionSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: _Avatar(user),
              title: Text(user['display_name'].toString()),
              subtitle: Text(
                [
                  user['designation'],
                  user['company_name'],
                ].whereType<String>().join(' · '),
              ),
            ),
            for (final entry in <String, String>{
              'profile': 'View business profile',
              if (manage) ...{
                if (p['role'] == 'listener' &&
                    p['can_publish_audio'] != true) ...{
                  if (!t.handRaised(p)) 'invite': 'Invite to speak',
                } else ...{
                  'mute': 'Mute speaker',
                  'demote': 'Move to audience',
                },
                if (host) ...{
                  if (!t.globalRoom)
                    if (p['role'] == 'moderator')
                      'revoke_moderator': 'Remove moderator role'
                    else
                      'grant_moderator': 'Make moderator',
                  'transfer_host': 'Transfer hosting',
                },
                'remove': 'Remove from discussion',
                'ban': 'Ban from discussion',
              },
            }.entries)
              ListTile(
                title: Text(entry.value),
                onTap: () => Navigator.pop(c, entry.key),
              ),
          ],
        ),
      ),
    );
    if (!mounted || session != t.session || action == null) return;
    if (action == 'profile') {
      await Navigator.pushNamed(context, '/peer-profile', arguments: id);
      return;
    }
    if (action == 'invite') {
      await t.act('speaker-invites', body: {'user_id': id});
      return;
    }
    if (await _confirm(
          context,
          '${action.replaceAll('_', ' ')} · ${user['display_name']}?',
        ) &&
        mounted &&
        session == t.session) {
      await t.act('participants/$id/$action');
    }
  }

  Widget raisedHandCard(RaisedHandEntity hand, RaisedHandsState handsState) =>
      RaisedHandRequestCard(
        hand: hand,
        isProcessing: handsState.workingRequestIds.contains(hand.id),
        onApprove: () => widget.handsBloc.add(
          RaisedHandDecisionRequested(requestId: hand.id, approve: true),
        ),
        onDecline: () => widget.handsBloc.add(
          RaisedHandDecisionRequested(requestId: hand.id, approve: false),
        ),
      );

  Widget peer(Json p, RaisedHandsSnapshotEntity handsSnapshot) {
    final user = p['user'];
    if (user is! Json) return const SizedBox.shrink();
    final active =
        t.speaking != null && p['rtc_uid']?.toString() == t.speaking.toString();
    final role = p['role']?.toString() ?? 'listener';
    final stage = role != 'listener';
    final (label, background, ink) = switch (role) {
      'host' => ('Host', 0xffdeebff, 0xff163e80),
      'moderator' => ('Moderator', 0xffeae5ff, 0xff48348e),
      _ => ('Speaker', 0xffd4f9e2, 0xff116139),
    };
    final userId = p['user_id']?.toString();
    final handRaised =
        !t.globalRoom &&
        (userId == handsSnapshot.ownUserId
            ? handsSnapshot.isRaised
            : handsSnapshot.raisedUserIds.contains(userId) ||
                  (t.isHost &&
                      handsSnapshot.pendingHands.any(
                        (h) => h.userId == userId,
                      )));
    return SizedBox(
      width: stage ? 94 : 68,
      child: InkWell(
        onTap: () => perform(() => participant(p)),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 3,
                  color: active
                      ? AppColor.success
                      : Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: 0),
                ),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _Avatar(user, radius: stage ? 32 : 24),
                  if (active)
                    const Positioned(
                      bottom: -5,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColor.success,
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            semanticLabel: 'Speaking',
                            size: 15,
                            color: AppColor.white,
                          ),
                        ),
                      ),
                    ),
                  if (handRaised)
                    Positioned(
                      top: -4,
                      right: -5,
                      child: Semantics(
                        label: 'Hand raised',
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppColor.warning,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.front_hand_rounded,
                            size: 13,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              user['display_name']?.toString() ?? 'Peer',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (stage || active)
              Container(
                margin: const EdgeInsets.only(top: 3),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Color(stage ? background : 0xffd4f9e2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  stage ? label : 'Speaking',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(stage ? ink : 0xff253048),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<RaisedHandsBloc, RaisedHandsState>(
    bloc: widget.handsBloc,
    builder: (context, handsState) => ListenableBuilder(
      listenable: t,
      builder: (context, _) {
        if (t.session != session) {
          return Scaffold(
            appBar: const AppCommonBar(
              title: 'Group Discussion',
              showBack: true,
            ),
            body: Center(
              child: Text(
                t.error.isEmpty ? 'You left the discussion.' : t.error,
              ),
            ),
          );
        }
        final invite = t.invitation;
        return PopScope(
          onPopInvokedWithResult: (popped, _) {
            if (popped && session == t.session) t.minimize(true);
          },
          child: Scaffold(
            appBar: AppCommonBar(
              title: 'Group Discussion',
              showBack: true,
              actions: [
                if (!t.globalRoom && t.room?['scope']?.toString() == 'public')
                  IconButton(
                    tooltip: 'Share discussion',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => perform(() => _sharePublicRoom(t.room!)),
                  ),
                if (t.canInvitePeers)
                  IconButton(
                    tooltip: 'Add peers',
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    onPressed: () async {
                      final message = await discussionSheet<String>(
                        context: context,
                        builder: (_) => _InvitePeers(t),
                      );
                      if (context.mounted &&
                          message != null &&
                          t.session == session) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(message)));
                      }
                    },
                  ),
                if (t.chatAllowed)
                  IconButton(
                    tooltip: 'Discussion chat',
                    icon: const Icon(Icons.chat_bubble_outline),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => _RoomChat(t)),
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: t.sync,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (t.endsAt case final end?) ...[
                      Center(child: _RoomCountdown(end)),
                      const SizedBox(height: 14),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: AppColor.brandGradient,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const RoomTitleWaveform(),
                        ],
                      ),
                    ),
                    if (!t.globalRoom && t.handApproved && t.canSpeak)
                      Card(
                        color: const Color(0xffe9f7f0),
                        child: ListTile(
                          leading: const Icon(
                            Icons.check_circle_outline,
                            color: Color(0xff13845c),
                          ),
                          title: const Text('The host approved your request'),
                          subtitle: const Text(
                            'You can unmute and speak when you’re ready.',
                          ),
                          trailing: IconButton(
                            tooltip: 'Dismiss',
                            onPressed: t.dismissHandApproval,
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ),
                    if (t.error.isNotEmpty)
                      ListTile(
                        title: Text(t.error),
                        trailing: TextButton(
                          onPressed: t.sync,
                          child: const Text('Retry'),
                        ),
                      ),
                    if (invite != null)
                      Card(
                        child: Column(
                          children: [
                            const Text('You’re invited to speak'),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      perform(() => t.refresh(accept: invite)),
                                  child: const Text('Accept muted'),
                                ),
                                TextButton(
                                  onPressed: () => perform(
                                    () => t.act(
                                      'speaker-invites/${segment(invite)}/decline',
                                    ),
                                  ),
                                  child: const Text('Decline'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),
                    if (!t.globalRoom) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'On stage',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                          ),
                          _countPill(context, t.stage.length),
                        ],
                      ),
                      const SizedBox(height: 9),
                      if (t.stage.isEmpty)
                        const Center(
                          child: Text('The stage is quiet right now.'),
                        )
                      else
                        Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          runSpacing: 14,
                          children: t.stage
                              .map(
                                (participant) =>
                                    peer(participant, handsState.snapshot),
                              )
                              .toList(),
                        ),
                    ],
                    if (handsState.status == RaisedHandsStatus.error &&
                        handsState.errorMessage != null)
                      Text(handsState.errorMessage!),
                    if (t.isHost && !t.globalRoom) ...[
                      const SizedBox(height: 10),
                      for (final hand in handsState.snapshot.pendingHands)
                        raisedHandCard(hand, handsState),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Just Listening',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                        _countPill(context, t.audienceCount),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      alignment: WrapAlignment.spaceEvenly,
                      runSpacing: 12,
                      children: t.audience
                          .map(
                            (participant) =>
                                peer(participant, handsState.snapshot),
                          )
                          .toList(),
                    ),
                    if (t.lastPage > 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: t.page > 1
                                ? () {
                                    t.page--;
                                    t.sync();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('${t.page} / ${t.lastPage}'),
                          IconButton(
                            onPressed: t.page < t.lastPage
                                ? () {
                                    t.page++;
                                    t.sync();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  children: [
                    if (t.canSpeak)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface,
                          minimumSize: const Size(130, 48),
                        ),
                        onPressed: busy
                            ? null
                            : () =>
                                  perform(() => t.setMic(!t.mic, report: true)),
                        icon: Icon(t.mic ? Icons.mic : Icons.mic_off),
                        label: Text(t.mic ? 'Mute' : 'Unmute'),
                      )
                    else if (t.role == 'listener' &&
                        t.handsAllowed &&
                        invite == null)
                      OutlinedButton.icon(
                        onPressed:
                            busy ||
                                t.changingHand ||
                                handsState.snapshot.isRaised
                            ? null
                            : () => widget.handsBloc.add(
                                const RaisedHandSetRequested(true),
                              ),
                        icon: Icon(
                          handsState.snapshot.isRaised
                              ? Icons.hourglass_top_rounded
                              : Icons.front_hand_outlined,
                        ),
                        label: Text(
                          handsState.snapshot.isRaised
                              ? 'Request pending'
                              : 'Raise hand',
                        ),
                      ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColor.primaryPink,
                        foregroundColor: AppColor.white,
                        minimumSize: const Size(130, 48),
                      ),
                      icon: const Icon(Icons.call_end_rounded),
                      onPressed: () => perform(leaveRoom),
                      label: const Text('Leave'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _countPill(BuildContext context, Object count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xffedf2fb),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      '$count',
      style: const TextStyle(
        color: Color(0xff263f70),
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
