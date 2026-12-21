part of 'live_rooms.dart';

class _InvitePeers extends StatefulWidget {
  const _InvitePeers(this.talk);
  final TalkSession talk;
  @override
  State<_InvitePeers> createState() => _InvitePeersState();
}

class _InvitePeersState extends State<_InvitePeers> {
  TalkSession get talk => widget.talk;
  late final session = talk.session;
  final selected = <String, Json>{};
  Map<String, Json> results = {};
  Timer? debounce;
  int revision = 0;
  bool searching = false, sending = false;
  String error = '';
  bool get available => talk.session == session && talk.canInvitePeers;

  @override
  void initState() {
    super.initState();
    search('');
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  void search(String query) {
    debounce?.cancel();
    final version = ++revision;
    setState(() {
      searching = true;
      results = {};
      error = '';
    });
    debounce = Timer(const Duration(milliseconds: 200), () async {
      if (!available) return;
      try {
        final peers = await talk.peerSearch!(query.trim());
        if (mounted && version == revision) setState(() => results = peers);
      } catch (_) {
        if (mounted && version == revision)
          error = 'Could not load peers. Try searching again.';
      } finally {
        if (mounted && version == revision) setState(() => searching = false);
      }
    });
  }

  Future<void> send() async {
    if (sending || !available) return;
    final ids = selected.keys.toSet().difference(talk.excludedPeers).toList();
    if (ids.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      sending = true;
      error = '';
    });
    try {
      final response = await talk.api.post(
        'rooms/${segment(talk.room!['id'])}/invitations',
        {'user_ids': ids},
      );
      if (!available) return;
      final count = int.tryParse(response['invited_count'].toString());
      final confirmed = TalkSession.confirmedInvites(response, ids);
      talk.invitedPeers.addAll(confirmed);
      if (!mounted) return;
      if (count == null || count == 0) {
        error = count == null
            ? 'Invitation delivery could not be confirmed.'
            : 'No new invitations were sent.';
        return;
      }
      final failed = await talk.messageInvitees(
        talk.room!,
        live: true,
        guests: confirmed,
      );
      if (!mounted || !available) return;
      final missed = count - confirmed.length + failed;
      Navigator.pop(
        context,
        'Invitations sent: $count of ${ids.length}${missed > 0 ? ". Direct messages not sent: $missed." : ""}',
      );
    } catch (e) {
      error = _message(e);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: talk,
    builder: (context, _) {
      if (!available)
        return const ListTile(
          title: Text(
            'Only the current host can invite peers to a live private room.',
          ),
        );
      final excluded = talk.excludedPeers;
      final chosen = selected.keys.toSet().difference(excluded);
      final entries = {
        ...selected,
        ...results,
      }.entries.where((e) => !excluded.contains(e.key)).toList();
      final footer = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chosen.isNotEmpty)
            const Text('Also sends a one-to-one chat invitation from you.'),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: chosen.isEmpty || sending ? null : send,
              child: Text(sending ? 'Sending…' : 'Invite (${chosen.length})'),
            ),
          ),
        ],
      );
      return FractionallySizedBox(
        heightFactor: .92,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight <
                160 + MediaQuery.textScalerOf(context).scale(60);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              Text(
                                'Add peers',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              TextField(
                                enabled: !sending,
                                onChanged: search,
                                decoration: const InputDecoration(
                                  hintText: 'Search peers',
                                  prefixIcon: Icon(Icons.search),
                                ),
                              ),
                              if (error.isNotEmpty)
                                Text(
                                  error,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              if (searching)
                                const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else if (entries.isEmpty && error.isEmpty)
                                const Text('No new peers found.'),
                            ],
                          ),
                        ),
                        SliverList.builder(
                          itemCount: entries.length,
                          itemBuilder: (context, i) {
                            final id = entries[i].key, p = entries[i].value;
                            final checked = chosen.contains(id);
                            void toggle() {
                              if (sending) return;
                              setState(() {
                                if (checked) {
                                  selected.remove(id);
                                } else {
                                  selected[id] = p;
                                }
                              });
                            }

                            return Row(
                              children: [
                                Expanded(
                                  child: PeerCard(
                                    peer: PeerEntity(
                                      id: id,
                                      displayName:
                                          p['display_name']?.toString() ??
                                          'Peer',
                                      designation: p['designation']?.toString(),
                                      companyName: p['company_name']
                                          ?.toString(),
                                      city: p['city']?.toString(),
                                      category: p['category']?.toString(),
                                      profilePhotoUrl: p['profile_photo_url']
                                          ?.toString(),
                                      isPro: p['is_pro'] == true,
                                      isVerified: p['is_verified'] == true,
                                      isOnline: p['is_online'] == true,
                                    ),
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    showActions: false,
                                    onTap: toggle,
                                    onBookmark: () {},
                                  ),
                                ),
                                Checkbox(
                                  value: checked,
                                  onChanged: sending ? null : (_) => toggle(),
                                ),
                              ],
                            );
                          },
                        ),
                        if (compact) SliverToBoxAdapter(child: footer),
                      ],
                    ),
                  ),
                  if (!compact) footer,
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

Widget _industryPicker(
  Map<String, String> labels,
  String? selected,
  ValueChanged<String?> change,
) {
  return DiscussionChoice(
    title: 'Industry',
    options: {'': 'All industries', ...labels},
    value: selected ?? '',
    onChanged: (v) => change(v.isEmpty ? null : v),
  );
}

Future<void> _showAttendance(
  BuildContext context,
  List<Json> peers,
  AttendeeProfile? lookup,
  Future<Map<String, Json>> Function(String)? directory,
) {
  final profiles = <String, Future<Json>>{};
  Future<Json> details(String id, Json attendee) async {
    final name = attendee['display_name']?.toString().trim() ?? '';
    if (directory != null && name.isNotEmpty) {
      try {
        final match = (await directory(name))[id];
        if (match != null) {
          final fields = Map.of(match)
            ..removeWhere((_, v) => v == null || v == '');
          return {...attendee, ...fields};
        }
      } catch (_) {
        // Fall back to the member endpoint when directory search fails.
      }
    }
    if (lookup == null || !context.mounted) return attendee;
    final p = await lookup(id);
    return {
      ...attendee,
      if (p.displayName.trim().isNotEmpty) 'display_name': p.displayName,
      if (p.profilePhotoUrl != null) 'profile_photo_url': p.profilePhotoUrl,
      if (p.companyName != null) 'company_name': p.companyName,
      if (p.designation != null) 'designation': p.designation,
      if (p.city != null) 'city': p.city!.name,
      if (p.businessCategory != null) 'category': p.businessCategory,
      'is_verified': p.isVerified,
      'is_pro': p.isPro,
      'is_online': p.isOnline,
      'life_impacted_count': p.lifeImpactedCount,
    };
  }

  return discussionSheet<void>(
    context: context,
    builder: (c) => ListView.builder(
      shrinkWrap: true,
      itemCount: peers.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          return ListTile(
            title: Text(
              'Who joined (${peers.length})',
              style: Theme.of(c).textTheme.titleLarge,
            ),
          );
        }
        final attendee = peers[index - 1];
        final id = attendee['id']?.toString() ?? '';
        return FutureBuilder<Json>(
          key: ValueKey(id),
          future: id.isEmpty
              ? null
              : profiles.putIfAbsent(id, () => details(id, attendee)),
          builder: (context, result) {
            final peer = result.data ?? attendee;
            final model = PeerEntity(
              id: id,
              displayName: peer['display_name']?.toString() ?? 'Peer',
              profilePhotoUrl: peer['profile_photo_url']?.toString(),
              companyName: peer['company_name']?.toString(),
              designation: peer['designation']?.toString(),
              city: peer['city']?.toString(),
              category: peer['category']?.toString(),
              isVerified: peer['is_verified'] == true,
              isPro: peer['is_pro'] == true,
              isOnline: peer['is_online'] == true,
              lifeImpactedCount: int.tryParse(
                peer['life_impacted_count'].toString(),
              ),
            );
            return Stack(
              children: [
                PeerCard(
                  peer: model,
                  showActions: false,
                  onBookmark: () {},
                  margin: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  onTap: id.isEmpty
                      ? null
                      : () => Navigator.pushNamed(
                          context,
                          '/peer-profile',
                          arguments: id,
                        ),
                ),
                if (result.connectionState == ConnectionState.waiting)
                  const Positioned(
                    right: 24,
                    bottom: 14,
                    child: SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

List<Json> _items(Json response, String key) {
  final content = response[key] ?? response['items'] ?? response['data'];
  return rows(content is Json ? content['data'] ?? content['items'] : content);
}

int _lastPage(Json data, String key) {
  final inner = data[key];
  final meta =
      data['pagination'] ??
      data['meta'] ??
      (inner is Json ? inner['pagination'] ?? inner : data);
  return int.tryParse(meta is Json ? meta['last_page'].toString() : '') ?? 1;
}

class _History extends StatefulWidget {
  const _History(this.api, this.lookup, this.directory);
  final Future<Map<String, Json>> Function(String)? directory;
  final AttendeeProfile? lookup;
  final TalkApi api;
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  int page = 1, last = 1;
  List<Json> records = [];
  String error = '';
  bool loading = false;
  @override
  void initState() {
    super.initState();
    load(1);
  }

  Future<void> load(int next) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final data = await widget.api.request(
        'history',
        query: {'per_page': 20, 'page': next},
      );
      if (!mounted) return;
      records = _items(data, 'sessions');
      page = next;
      last = _lastPage(data, 'sessions');
    } catch (e) {
      error = _message(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('History')),
    body: SafeArea(
      child: loading
          ? _progress('Loading room history…')
          : RefreshIndicator(
              onRefresh: () => load(1),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (error.isNotEmpty) ...[
                    Text(error),
                    TextButton(
                      onPressed: () => load(page),
                      child: const Text('Retry'),
                    ),
                  ] else if (!loading && records.isEmpty)
                    Card(
                      elevation: 0,
                      color: const Color(0xfff5f7fb),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Icon(
                              Icons.forum_outlined,
                              size: 34,
                              color: Color(0xff71809b),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No conversations yet',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Your past discussions will appear here.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  for (final record in records) entry(record),
                  if (last > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: page > 1 ? () => load(page - 1) : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text('$page / $last'),
                        IconButton(
                          onPressed: page < last ? () => load(page + 1) : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    ),
  );
  Widget entry(Json record) {
    final room = record['room'];
    final peers = record['is_creator'] == true && record['attendees'] is List
        ? rows(record['attendees'])
        : null;
    final showList = peers != null && peers.isNotEmpty;
    final count = record['is_creator'] == true
        ? int.tryParse(record['attendees_count'].toString()) ?? peers?.length
        : null;
    final start = DateTime.tryParse(record['started_at'].toString())?.toLocal();
    final seconds = int.tryParse(record['duration_seconds'].toString());
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xffe7ebf2)),
      ),
      child: ListTile(
        onTap: showList
            ? () => _showAttendance(
                context,
                peers,
                widget.lookup,
                widget.directory,
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: const CircleAvatar(
          backgroundColor: Color(0xffedf2fb),
          child: Icon(Icons.graphic_eq_rounded, color: Color(0xff263f70)),
        ),
        title: Text(
          (record['room_name'] ??
                  (room is Json ? room['name'] : null) ??
                  record['name'] ??
                  'Group Discussion')
              .toString(),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (start != null)
              Text(
                '${MaterialLocalizations.of(context).formatMediumDate(start)} · ${TimeOfDay.fromDateTime(start).format(context)}',
              ),
            if (count != null)
              Text(
                count == 0
                    ? 'No other peers joined'
                    : '$count ${count == 1 ? 'peer' : 'peers'} joined',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xff263f70),
                ),
              ),
          ],
        ),
        trailing: showList
            ? const Icon(Icons.chevron_right)
            : seconds == null
            ? null
            : Text(
                '${seconds ~/ 60}m ${seconds % 60}s',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

class _RoomChat extends StatefulWidget {
  const _RoomChat(this.talk);
  final TalkSession talk;
  @override
  State<_RoomChat> createState() => _RoomChatState();
}

class _RoomChatState extends State<_RoomChat> {
  TalkSession get talk => widget.talk;
  late final String session;
  late int revision;
  final input = TextEditingController();
  final scrollController = ScrollController();
  final pages = <int, List<Json>>{};
  Timer? timer;
  bool busy = false, loading = false, pin = false, pending = false;
  int last = 1;
  String error = '';
  bool get available => mounted && session == talk.session && talk.chatAllowed;
  @override
  void initState() {
    super.initState();
    // Capture identity before any asynchronous transition.
    session = talk.session;
    revision = talk.chatVersion;
    talk.addListener(changed);
    timer = Timer.periodic(const Duration(seconds: 12), (_) => load());
    load();
  }

  void changed() {
    if (!mounted) return;
    if (!available) {
      timer?.cancel();
      setState(() {});
      return;
    }
    if (revision != talk.chatVersion) {
      revision = talk.chatVersion;
      load();
    }
    if (!talk.manages && pin) setState(() => pin = false);
  }

  @override
  void dispose() {
    timer?.cancel();
    talk.removeListener(changed);
    input.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> load([int page = 1]) async {
    if (!available) return;
    if (loading) {
      pending = true;
      return;
    }
    loading = true;
    try {
      final response = await talk.api.request(
        'sessions/$session/messages',
        query: {'per_page': 30, 'page': page},
      );
      if (!available) return;
      pages[page] = _items(response, 'messages');
      last = _lastPage(response, 'messages');
      pages.removeWhere((n, _) => n > last);
      error = '';
    } catch (e) {
      error = _message(e);
    } finally {
      loading = false;
      if (mounted) setState(() {});
      if (pending) {
        pending = false;
        unawaited(load());
      }
    }
  }

  Future<void> send({String? id, String? emoji}) async {
    final content = input.text.trim();
    if (busy || !available || (id == null && content.isEmpty)) return;
    setState(() => busy = true);
    try {
      final path = 'sessions/$session/messages';
      if (id == null) {
        await talk.api.post(path, {
          'content': content,
          'is_pinned': talk.manages && pin,
        });
        if (!available) return;
        input.clear();
        pin = false;
      } else {
        await talk.api.post('$path/${segment(id)}/react', {'emoji': emoji});
      }
      if (available) {
        await load();
        if (mounted && scrollController.hasClients) {
          await scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      }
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

  Widget message(Json item) {
    final user = item['user'] ?? item['sender'];
    final counts = item['reactions'];
    final mine = item['my_reactions'];
    final id = item['id']?.toString();
    return Card(
      elevation: 0,
      color: const Color(0xfff8f9fc),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (item['is_pinned'] == true)
                  const Icon(Icons.push_pin, size: 16),
                Expanded(
                  child: Text(
                    (user is Json
                            ? user['display_name'] ?? user['name'] ?? 'Peer'
                            : 'Peer')
                        .toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xff20345d),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(item['content']?.toString() ?? ''),
            if (id != null)
              Wrap(
                spacing: 6,
                children: [
                  for (final emoji in ['👏', '❤️', '💡', '👍'])
                    ActionChip(
                      backgroundColor: mine is List && mine.contains(emoji)
                          ? const Color(0xffe6edfb)
                          : null,
                      label: Text(
                        '$emoji ${counts is Json ? counts[emoji] ?? 0 : rows(counts).where((e) => e["emoji"] == emoji).firstOrNull?["count"] ?? 0}',
                      ),
                      onPressed: busy ? null : () => send(id: id, emoji: emoji),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seen = <dynamic>{};
    final messages = [
      for (final list in pages.values)
        for (final item in list)
          if (item['id'] == null || seen.add(item['id'])) item,
    ];
    return Scaffold(
      appBar:
          MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom -
                  MediaQuery.paddingOf(context).vertical <
              160
          ? null
          : AppBar(title: const Text('Room chat')),
      body: SafeArea(
        child: !available
            ? const Center(child: Text('Room chat is unavailable.'))
            : Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: load,
                      child: ListView(
                        reverse: true,
                        controller: scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        children: [
                          if (error.isNotEmpty) ...[
                            Text(error),
                            TextButton(
                              onPressed: () => load(),
                              child: const Text('Retry'),
                            ),
                          ] else if (messages.isEmpty)
                            loading
                                ? const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                : const Padding(
                                    padding: EdgeInsets.all(28),
                                    child: Center(
                                      child: Text('Start the conversation.'),
                                    ),
                                  ),
                          ...messages.map(message),
                          if (pages.length < last)
                            TextButton(
                              onPressed: loading
                                  ? null
                                  : () => load(pages.length + 1),
                              child: const Text('More messages'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Row(
                      children: [
                        if (talk.manages)
                          IconButton(
                            tooltip: 'Pin message',
                            onPressed: busy
                                ? null
                                : () => setState(() => pin = !pin),
                            icon: Icon(
                              pin ? Icons.push_pin : Icons.push_pin_outlined,
                            ),
                          ),
                        Expanded(
                          child: TextField(
                            controller: input,
                            enabled: !busy,
                            minLines: 1,
                            maxLines:
                                MediaQuery.sizeOf(context).height -
                                        MediaQuery.viewInsetsOf(
                                          context,
                                        ).bottom <
                                    260
                                ? 1
                                : 3,
                            decoration: InputDecoration(
                              hintText: 'Write a message',
                              filled: true,
                              fillColor: const Color(0xfff5f7fb),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(24),
                                ),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(24),
                                ),
                                borderSide: BorderSide(
                                  color: Color(0xffe7ebf2),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Send',
                          onPressed: busy ? null : () => send(),
                          icon: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
