import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'discussion_action_style.dart';
import 'widgets/discussion_choice_chip.dart';
import 'bloc/raised_hands_bloc.dart';
import 'bloc/raised_hands_event.dart';
import 'discussion_sheet.dart';
import '../../../core/theme/app_color.dart';
import '../../../core/widgets/app_common_bar.dart';
import '../../../core/services/deep_link_service.dart';
import '../talk_session.dart';
import '../talk_api.dart';
import 'live_rooms.dart';

part 'preview_model.dart';
part 'stage.dart';
part 'host.dart';

/// Owns the in-memory conversation independently of the route that opened it.
class PeersTalkSession extends StatefulWidget {
  const PeersTalkSession({
    super.key,
    required this.navigator,
    required this.child,
    this.signOut,
    this.live = false,
    this.circles,
    this.industries,
    this.connections,
    this.sendInviteMessage,
    this.attendeeProfile,
    this.ownIndustryId,
    this.ownIndustryName,
    this.createRaisedHandsBloc,
  }) : assert(!live || createRaisedHandsBloc != null);
  final bool live;
  final Future<Map<String, String>> Function()? industries;
  final Map<String, String> Function()? circles;
  final Future<Map<String, Json>> Function(String)? connections;
  final Future<void> Function(String, String)? sendInviteMessage;
  final AttendeeProfile? attendeeProfile;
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
          peerSearch: widget.connections,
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
          circles: widget.circles,
          industries: widget.industries,
          connections: widget.connections,
          attendeeProfile: widget.attendeeProfile,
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
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      ListenableBuilder(
        listenable: live ?? model,
        builder: (context, _) {
          final roomName = live?.name ?? model.active?.name;
          if (!(live?.mini ?? model.mini) ||
              roomName == null ||
              MediaQuery.viewInsetsOf(context).bottom > 0) {
            return const SizedBox.shrink();
          }
          return SafeArea(
            minimum: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, box) {
                final width = math.min(304.0, box.maxWidth);
                final height = _Dock.heightFor(context, roomName, width);
                final dx = math.max(0.0, box.maxWidth - width);
                final dy = math.max(0.0, box.maxHeight - height);
                return ValueListenableBuilder<Offset?>(
                  valueListenable: position,
                  builder: (context, value, _) {
                    final x = (value?.dx ?? dx).clamp(0.0, dx).toDouble();
                    final y = (value?.dy ?? dy - 92).clamp(0.0, dy).toDouble();
                    return Stack(
                      children: [
                        Positioned(
                          left: x,
                          top: y,
                          width: width,
                          height: height,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanUpdate: (event) {
                              final current = position.value ?? Offset(x, y);
                              position.value = Offset(
                                (current.dx.clamp(0.0, dx) + event.delta.dx)
                                    .clamp(0.0, dx)
                                    .toDouble(),
                                (current.dy.clamp(0.0, dy) + event.delta.dy)
                                    .clamp(0.0, dy)
                                    .toDouble(),
                              );
                            },
                            child: _Dock(
                              model,
                              navigator: widget.navigator,
                              live: live,
                              handsBloc: raisedHands,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    ],
  );
}

class PeersTalkEntry extends StatefulWidget {
  const PeersTalkEntry({super.key});
  static void open(BuildContext context) => _open(context, null);
  static void _open(BuildContext context, _Preview? preview) {
    final owner = context.findAncestorStateOfType<_SessionState>();
    final options = owner?.widget;
    final live = owner?.live;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => live != null && options != null
            ? LiveRooms(
                live,
                circles: options.circles,
                industries: options.industries,
                connections: options.connections,
                attendeeProfile: options.attendeeProfile,
                ownIndustryId: options.ownIndustryId,
                ownIndustryName: options.ownIndustryName,
                handsBloc: owner!.hands!,
              )
            : owner != null || preview != null
            ? PeersTalkScreen._(owner?.model ?? preview!)
            : const PeersTalkScreen(),
      ),
    );
  }

  static bool matches(String query) =>
      'group discussion global room live audio networking'.contains(
        query.trim().toLowerCase(),
      );

  @override
  State<PeersTalkEntry> createState() => _EntryState();
}

class _EntryState extends State<PeersTalkEntry> {
  late final owner = context.findAncestorStateOfType<_SessionState>();
  late final model = owner?.model ?? _Preview();
  @override
  void dispose() {
    if (owner == null) model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Column(
      children: [
        if (owner == null && model.mini)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _Dock(model),
          ),
        banner(context),
      ],
    ),
  );
  Widget banner(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
    child: Material(
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff102756), Color(0xff243f98), Color(0xff702660)],
          ),
        ),
        child: InkWell(
          onTap: () => PeersTalkEntry._open(context, model),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColor.brandGradient,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(11),
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Group Discussion',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Open Mic · Open for all Peers',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Dock extends StatelessWidget {
  static const titleStyle = TextStyle(
    inherit: false,
    color: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.25,
  );

  static double heightFor(BuildContext context, String name, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    // Reserve space for the waveform, separators, gaps and close button.
    final title = TextPainter(
      text: TextSpan(text: name, style: titleStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 3,
    )..layout(maxWidth: math.max(1.0, width - 133));
    final height = title.height + scaler.scale(13) * 1.3 + 18;
    title.dispose();
    return math.max(62.0, height.ceilToDouble());
  }

  const _Dock(this.model, {this.navigator, this.live, this.handsBloc});
  final TalkSession? live;
  final RaisedHandsBloc? handsBloc;
  final GlobalKey<NavigatorState>? navigator;
  final _Preview model;
  @override
  Widget build(BuildContext context) {
    final room = model.active;
    final name = live?.name ?? room!.name;
    final count =
        live?.count ??
        (room!.count +
            1 -
            model.blocked
                .where(
                  (id) =>
                      !room.removed.contains(id) &&
                      (!room.mine ||
                          room.invited.contains(id) ||
                          room.stage.contains(id)),
                )
                .length);
    const divider = SizedBox(
      height: 32,
      child: VerticalDivider(width: 1, color: Colors.white24),
    );
    return Material(
      key: const ValueKey('peers-talk-wave'),
      color: const Color(0xff101a35),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xff9982ef)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff203358), Color(0xff0b1429)],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                excludeSemantics: true,
                label: live == null
                    ? (name == 'Open Mic'
                          ? 'Open Mic preview'
                          : 'Open $name preview')
                    : 'Open $name',
                button: true,
                onTap: () => restore(context, room),
                child: InkWell(
                  onTap: () => restore(context, room),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 68,
                        child: Center(child: _TalkWave()),
                      ),
                      divider,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.circle,
                                  size: 9,
                                  color: Color(0xff00efa1),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '$count listening',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                  ),
                ),
              ),
            ),
            divider,
            IconButton(
              onPressed: live == null ? model.leave : () => live!.leave(),
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                semanticLabel: 'Leave discussion',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void restore(BuildContext context, _Room? room) {
    final nav = navigator == null
        ? Navigator.of(context)
        : navigator!.currentState;
    if (nav != null && live != null) {
      openLiveRoom(nav, live!, handsBloc!);
      return;
    }
    if (nav != null && room != null && model.active == room) {
      _open(nav, model, room);
    }
  }
}

class _TalkWave extends StatefulWidget {
  const _TalkWave();
  @override
  State<_TalkWave> createState() => _TalkWaveState();
}

class _TalkWaveState extends State<_TalkWave>
    with SingleTickerProviderStateMixin {
  late final phase = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      phase.stop();
    } else if (!phase.isAnimating) {
      phase.repeat();
    }
  }

  @override
  void dispose() {
    phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox(
      width: 44,
      height: 36,
      child: AnimatedBuilder(
        animation: phase,
        builder: (_, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int i = 0; i < 6; i++)
              Container(
                width: 4,
                height:
                    5 +
                    (15 - (3 - i).abs() * 3) *
                        (1 + math.sin(phase.value * 2 * math.pi - i * .95)),
                decoration: BoxDecoration(
                  color: Color.lerp(
                    const Color(0xff00efa1),
                    const Color(0xff00d8c4),
                    i / 5,
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

void _open(NavigatorState nav, _Preview model, _Room room) {
  model.mini = false;
  model.update();
  nav.push(MaterialPageRoute<void>(builder: (_) => _Stage(model, room)));
}

class PeersTalkScreen extends StatefulWidget {
  const PeersTalkScreen({super.key}) : _shared = null;
  const PeersTalkScreen._(this._shared);
  final _Preview? _shared;
  @override
  State<PeersTalkScreen> createState() => _HomeState();
}

class _HomeState extends State<PeersTalkScreen> {
  late final _Preview model;
  bool owns = false;
  final search = TextEditingController();
  String tab = 'Live now', topic = 'All';
  @override
  void initState() {
    super.initState();
    final shared =
        widget._shared ??
        context.findAncestorStateOfType<_SessionState>()?.model;
    owns = shared == null;
    model = shared ?? _Preview();
  }

  @override
  void dispose() {
    search.dispose();
    if (owns) model.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final room = await Navigator.push<_Room>(
      context,
      MaterialPageRoute(builder: (_) => const _Host()),
    );
    if (room == null || !mounted) return;
    setState(() {
      model.rooms.insert(1, room);
      search.clear();
      topic = 'All';
      tab = 'My discussions';
    });
    model.log('Created ${room.name}');
  }

  Widget card(_Room r) {
    final global = r.global;
    final ink = global ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final sub = global
        ? Colors.white70
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: global
                ? const LinearGradient(
                    colors: [
                      Color(0xff102654),
                      Color(0xff244796),
                      Color(0xff553682),
                    ],
                    end: Alignment.bottomRight,
                  )
                : null,
          ),
          child: InkWell(
            onTap: () {
              if (model.active != null && model.active != r) {
                _notice(
                  context,
                  'Leave your current preview before opening another discussion.',
                );
                return;
              }
              _open(Navigator.of(context), model, r);
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        global ? Icons.public : Icons.groups_outlined,
                        color: sub,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          r.scope,
                          style: TextStyle(color: sub, fontSize: 12),
                        ),
                      ),
                      if (r.date == null && !r.ended)
                        const Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            Icons.graphic_eq_rounded,
                            size: 16,
                            color: Color(0xff047857),
                          ),
                          label: Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xff065f46),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          side: BorderSide.none,
                          backgroundColor: Color(0xffd1fae5),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.name,
                    style: TextStyle(
                      color: ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(r.topic, style: TextStyle(color: sub)),
                  const SizedBox(height: 14),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final i
                          in [r.host, ...r.stage.where((i) => i != r.host)]
                              .where(
                                (i) =>
                                    !r.removed.contains(i) &&
                                    !model.blocked.contains(i),
                              )
                              .take(3))
                        _Face(i, size: 30),
                      Text(
                        r.ended
                            ? 'Ended'
                            : r.date != null
                            ? _when(context, r.date!)
                            : '${r.count + (r.mine || model.active == r ? 1 : 0)} peers',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, color: ink, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final rooms = model.rooms.skip(1).where((r) {
        final matches = switch (tab) {
          'Upcoming' => r.date != null && !r.ended,
          'My discussions' => r.mine || r.reminder,
          _ => r.date == null && !r.ended,
        };
        return matches &&
            (topic == 'All' || topic == r.category) &&
            '${r.name} ${r.scope} ${r.topic}'.toLowerCase().contains(
              search.text.trim().toLowerCase(),
            );
      }).toList();
      return Scaffold(
        appBar: AppCommonBar(
          title: 'Group Discussion',
          showBack: Navigator.canPop(context),
          actions: [
            IconButton(
              tooltip: 'Activity',
              onPressed: () => discussionSheet<void>(
                context: context,
                builder: (_) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      const ListTile(title: Text('Preview activity')),
                      for (final a in model.activity) ListTile(title: Text(a)),
                      if (model.activity.isEmpty)
                        const ListTile(
                          title: Text(
                            'Your reminders and invitations will appear here.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Preview • Sample conversations · Audio off'),
              ),
              card(model.rooms.first),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search discussions',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 2,
                children: [
                  for (final t in [
                    'Live now',
                    'Upcoming',
                    'My discussions',
                  ])
                    DiscussionChoiceChip(
                      label: t,
                      selected: tab == t,
                      onTap: () => setState(() => tab = t),
                    ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final t in ['All', ..._topics])
                      TextButton(
                        onPressed: () => setState(() => topic = t),
                        child: Text(
                          t,
                          style: TextStyle(
                            fontWeight: topic == t
                                ? FontWeight.w500
                                : FontWeight.normal,
                            decoration: topic == t
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                tab == 'Live now' ? 'Recommended for you' : tab,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (rooms.isEmpty)
                const Text(
                  'No discussions here yet. Try another filter or start a discussion.',
                ),
              ...rooms.map(card),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (model.mini &&
                    context.findAncestorStateOfType<_SessionState>() == null)
                  _Dock(model),
                FilledButton.icon(
                  style: discussionActionStyle,
                  onPressed: create,
                  icon: const Icon(Icons.add),
                  label: const Text('Start a discussion'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
