import 'package:dio/dio.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/cache_store.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../models/peer_profile_model.dart';
import '../models/speed_networking_event_model.dart';
import '../models/speed_networking_heartbeat_model.dart';
import '../models/speed_networking_match_model.dart';
import '../models/speed_networking_summary_model.dart';
import '../models/speed_networking_history_page_model.dart';

abstract class SpeedNetworkingRemoteDataSource {
  Future<SpeedNetworkingEventModel?> getActiveEvent();
  Future<SpeedNetworkingEventModel?> getEventDetails(String eventId);
  Future<SpeedNetworkingMatchModel> joinEvent(String eventId);
  Future<Map<String, dynamic>> registerEvent(String eventId);
  Future<bool> verifyPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });
  Future<SpeedNetworkingHeartbeatModel> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  });
  Future<SpeedNetworkingMatchModel> getNextMatch(String eventId);
  Future<SpeedNetworkingMatchModel?> submitMatchAction({
    required String eventId,
    required String action,
    required String peerId,
    String? channelId,
    String? matchId,
    String? reason,
    String? idempotencyKey,
  });
  Future<List<PeerProfileModel>> getBlockedPeers();
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileModel? peerProfile,
  });
  Future<void> unblockPeer(String peerId);
  Future<void> leaveEvent(String eventId);
  Future<SpeedNetworkingSummaryModel> getSummary(String eventId);
  Future<SpeedNetworkingHistoryPageModel> getHistory({
    int page = 1,
    int perPage = 15,
  });
  Future<void> saveMeetingNotes({
    required String eventId,
    required String peerId,
    required String notes,
    String? p2pMeetingId,
  });
}

class SpeedNetworkingRemoteDataSourceImpl
    implements SpeedNetworkingRemoteDataSource {
  final DioClient dioClient;

  static const String _knownEventsCacheKey = 'cached_sn_known_events_v1';
  static const String _historyCacheKey = 'cached_sn_history_v1';
  static const String _blockedPeerIdsCacheKey =
      'speed_networking_blocked_peer_ids_v1';
  static const String _blockedPeersMetaCacheKey =
      'speed_networking_blocked_peers_meta_v1';
  static const String _meetingNotesCacheKey =
      'speed_networking_meeting_notes_v1';
  static const String _skippedPeersByEventCacheKey =
      'speed_networking_skipped_peers_by_event_v1';
  static const String _connectedPeersByEventCacheKey =
      'speed_networking_connected_peers_by_event_v1';
  static const Set<String> _skippedStatusValues = {
    'skip',
    'skipped',
    'declined',
    'rejected',
    'blocked',
    'cancelled',
    'preview',
    'waiting',
    'timeout',
    'expired',
  };

  Future<SpeedNetworkingEventModel?>? _inFlightActiveEventFuture;

  SpeedNetworkingRemoteDataSourceImpl(this.dioClient);

  CacheStore get _cache => dioClient.cacheStore ?? HiveCacheStore();

  Future<void> _saveKnownEventMeta(
    SpeedNetworkingEventModel event, {
    String? occurrenceId,
    bool? forceRegistered,
  }) async {
    if (event.id.isEmpty) return;
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _knownEventsCacheKey,
      );
      final map = <String, Map<String, dynamic>>{};
      if (raw is Map) {
        for (final entry in raw.entries) {
          if (entry.value is Map) {
            map[entry.key.toString()] = Map<String, dynamic>.from(
              entry.value as Map,
            );
          }
        }
      }
      final prev = map[event.id] ?? <String, dynamic>{};
      final prevReg = prev['is_registered'] == true;
      final prevPaid = prev['has_paid'] == true;
      final prevOcc = prev['occurrence_id']?.toString() ?? '';
      final resolvedOcc =
          (occurrenceId != null && occurrenceId.trim().isNotEmpty)
          ? occurrenceId.trim()
          : prevOcc;
      final isPaidEv = event.isPaid || event.ticketPrice > 0;
      final effectivePaid = isPaidEv && (event.hasPaid || prevPaid);
      final effectiveReg = isPaidEv
          ? ((forceRegistered ?? (event.isRegistered || prevReg)) &&
                effectivePaid)
          : (forceRegistered ?? (event.isRegistered || prevReg));

      map[event.id] = {
        'id': event.id,
        'event_id': event.id,
        if (resolvedOcc.isNotEmpty) 'occurrence_id': resolvedOcc,
        'title': event.title.isNotEmpty
            ? event.title
            : (prev['title']?.toString() ?? 'Speed Networking Event'),
        'scheduled_start_time': event.scheduledStartTime,
        'actual_start_time': event.actualStartTime,
        'scheduled_end_time': event.scheduledEndTime,
        'total_rounds': event.totalRounds,
        'status': event.status,
        'is_paid': isPaidEv,
        'has_paid': effectivePaid,
        'is_registered': effectiveReg,
      };
      await _cache.set(AppCacheBoxes.appCacheBox, _knownEventsCacheKey, map);
    } catch (_) {}
  }

  Future<void> _markEventRegisteredInCache(
    String eventId, {
    String? occurrenceId,
    String? registrationId,
    bool? hasPaid,
  }) async {
    if (eventId.isEmpty) return;
    try {
      final map = await _getKnownEventsMeta();
      final prev =
          map[eventId] ?? <String, dynamic>{'id': eventId, 'event_id': eventId};
      prev['is_registered'] = true;
      if (hasPaid != null) {
        prev['has_paid'] = hasPaid;
      }
      if (occurrenceId != null && occurrenceId.trim().isNotEmpty) {
        prev['occurrence_id'] = occurrenceId.trim();
      }
      if (registrationId != null && registrationId.trim().isNotEmpty) {
        prev['registration_id'] = registrationId.trim();
      }
      map[eventId] = prev;
      await _cache.set(AppCacheBoxes.appCacheBox, _knownEventsCacheKey, map);
    } catch (_) {}
  }

  String _extractOccurrenceIdFromJson(
    Map<String, dynamic> json,
    String eventId,
  ) {
    final direct =
        (json['occurrence_id'] ??
                (json['occurrence'] is Map ? json['occurrence']['id'] : null) ??
                (json['occurrence'] is Map
                    ? json['occurrence']['occurrence_id']
                    : null) ??
                '')
            .toString()
            .trim();
    if (direct.isNotEmpty && direct != eventId) return direct;

    for (final listKey in ['upcoming_occurrences', 'occurrences']) {
      if (json[listKey] is List) {
        for (final item in (json[listKey] as List)) {
          if (item is Map) {
            final oid = (item['occurrence_id'] ?? item['id'] ?? '')
                .toString()
                .trim();
            if (oid.isNotEmpty && oid != eventId) {
              return oid;
            }
          }
        }
      }
    }
    return '';
  }

  Future<SpeedNetworkingEventModel> _enrichModelRegistration(
    SpeedNetworkingEventModel model, {
    String? occurrenceId,
  }) async {
    final isPaidEv = model.isPaid || model.ticketPrice > 0;
    bool hasPaid = isPaidEv && model.hasPaid;
    bool isReg = isPaidEv
        ? (model.isRegistered && hasPaid)
        : model.isRegistered;
    String? regId = model.registrationId;

    try {
      final known = await _getKnownEventsMeta();
      final meta = known[model.id];
      if (meta != null) {
        if (meta['has_paid'] == true) {
          hasPaid = true;
        }
        if (meta['is_registered'] == true && (!isPaidEv || hasPaid)) {
          isReg = true;
        }
        if ((regId == null || regId.isEmpty) &&
            meta['registration_id']?.toString().isNotEmpty == true) {
          regId = meta['registration_id'].toString();
        }
      }
    } catch (_) {}

    if (!isReg) {
      try {
        final regResp = await dioClient.dio.get(ApiEndpoints.myRegistrations);
        final data = regResp.data;
        List<dynamic> list = [];
        if (data is Map) {
          final inner = data['data'];
          if (inner is List) {
            list = inner;
          } else if (inner is Map) {
            list =
                (inner['items'] ?? inner['registrations'] ?? inner['data'])
                    as List<dynamic>? ??
                [];
          }
        } else if (data is List) {
          list = data;
        }
        for (final item in list.whereType<Map>()) {
          final evId =
              (item['event_id'] ??
                      (item['event'] is Map ? item['event']['id'] : null) ??
                      '')
                  .toString();
          final occId =
              (item['occurrence_id'] ??
                      (item['occurrence'] is Map
                          ? item['occurrence']['id']
                          : null) ??
                      '')
                  .toString();
          if (evId == model.id ||
              (occurrenceId != null &&
                  occurrenceId.isNotEmpty &&
                  occId == occurrenceId) ||
              occId == model.id) {
            regId ??= (item['registration_id'] ?? item['id'])?.toString();
            final payStat = (item['payment_status'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
            final regStat = (item['status'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
            final itemPaid =
                payStat == 'paid' ||
                payStat == 'completed' ||
                payStat == 'success' ||
                item['is_paid'] == true;
            if (isPaidEv) {
              if (itemPaid) {
                hasPaid = true;
                isReg = true;
              }
            } else if (regStat != 'pending_payment' && regStat != 'cancelled') {
              isReg = true;
            }
            break;
          }
        }
      } catch (_) {}
    }

    if (isReg == model.isRegistered &&
        hasPaid == model.hasPaid &&
        regId == model.registrationId) {
      return model;
    }

    return SpeedNetworkingEventModel(
      id: model.id,
      title: model.title,
      description: model.description,
      bannerUrl: model.bannerUrl,
      status: model.status,
      roundDurationSeconds: model.roundDurationSeconds,
      breakDurationSeconds: model.breakDurationSeconds,
      totalRounds: model.totalRounds,
      currentRound: model.currentRound,
      scheduledStartTime: model.scheduledStartTime,
      actualStartTime: model.actualStartTime,
      scheduledEndTime: model.scheduledEndTime,
      formattedStartAt: model.formattedStartAt,
      durationMinutes: model.durationMinutes,
      durationSeconds: model.durationSeconds,
      participantsCount: (isReg && model.participantsCount <= 0)
          ? 1
          : model.participantsCount,
      isRegistered: isReg,
      ticketPrice: model.ticketPrice,
      amount: model.amount,
      currency: model.currency,
      isPaid: model.isPaid,
      isFree: model.isFree,
      hasPaid: hasPaid,
      paymentRequired: isPaidEv ? !hasPaid : false,
      paymentStatus: hasPaid ? 'paid' : model.paymentStatus,
      circleId: model.circleId,
      circleName: model.circleName,
      circleRestricted: model.circleRestricted,
      canJoin: model.canJoin,
      registrationId: regId,
      razorpayPayload: model.razorpayPayload,
      actionButton: model.actionButton,
    );
  }

  Future<Map<String, Map<String, dynamic>>> _getKnownEventsMeta() async {
    final map = <String, Map<String, dynamic>>{};
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _knownEventsCacheKey,
      );
      if (raw is Map) {
        for (final entry in raw.entries) {
          if (entry.value is Map) {
            map[entry.key.toString()] = Map<String, dynamic>.from(
              entry.value as Map,
            );
          }
        }
      }
    } catch (_) {}
    return map;
  }

  Future<List<Map<String, dynamic>>> _getCachedHistory() async {
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _historyCacheKey,
      );
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveCachedHistory(List<Map<String, dynamic>> items) async {
    try {
      await _cache.set(AppCacheBoxes.appCacheBox, _historyCacheKey, items);
    } catch (_) {}
  }

  Future<Set<String>> _getBlockedPeerIds() async {
    final ids = <String>{};
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeerIdsCacheKey,
      );
      if (raw is List) {
        for (final item in raw) {
          final id = item?.toString().trim() ?? '';
          if (id.isNotEmpty) ids.add(id);
        }
      }
    } catch (_) {}
    return ids;
  }

  Future<Set<String>> _getPeerIdsForEvent(
    String cacheKey,
    String eventId,
  ) async {
    final cleanEventId = eventId.trim();
    if (cleanEventId.isEmpty) return <String>{};
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        cacheKey,
      );
      if (raw is Map && raw[cleanEventId] is List) {
        return (raw[cleanEventId] as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  Future<void> _setPeerIdsForEvent(
    String cacheKey,
    String eventId,
    Set<String> ids,
  ) async {
    final cleanEventId = eventId.trim();
    if (cleanEventId.isEmpty) return;
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        cacheKey,
      );
      final map = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};
      map[cleanEventId] = ids.toList();
      await _cache.set(AppCacheBoxes.appCacheBox, cacheKey, map);
    } catch (_) {}
  }

  Future<Set<String>> _getSkippedPeerIdsForEvent(String eventId) =>
      _getPeerIdsForEvent(_skippedPeersByEventCacheKey, eventId);

  Future<Set<String>> _getConnectedPeerIdsForEvent(String eventId) =>
      _getPeerIdsForEvent(_connectedPeersByEventCacheKey, eventId);

  Future<void> _markPeerSkippedForEvent(String eventId, String peerId) async {
    final cleanPeerId = peerId.trim();
    if (eventId.trim().isEmpty || cleanPeerId.isEmpty) return;
    final skipped = await _getSkippedPeerIdsForEvent(eventId);
    skipped.add(cleanPeerId);
    await _setPeerIdsForEvent(_skippedPeersByEventCacheKey, eventId, skipped);
  }

  Future<void> _markPeerConnectedForEvent(String eventId, String peerId) async {
    final cleanPeerId = peerId.trim();
    if (eventId.trim().isEmpty || cleanPeerId.isEmpty) return;
    final connected = await _getConnectedPeerIdsForEvent(eventId);
    connected.add(cleanPeerId);
    await _setPeerIdsForEvent(
      _connectedPeersByEventCacheKey,
      eventId,
      connected,
    );
    final skipped = await _getSkippedPeerIdsForEvent(eventId);
    if (skipped.remove(cleanPeerId)) {
      await _setPeerIdsForEvent(_skippedPeersByEventCacheKey, eventId, skipped);
    }
  }

  String _extractPeerIdFromMap(Map<String, dynamic> m) =>
      (m['id'] ??
              m['peer_id'] ??
              m['user_id'] ??
              m['_id'] ??
              m['attendee_id'] ??
              '')
          .toString()
          .trim();

  bool _isPeerMapSkippedOrInvalid(
    Map<String, dynamic> m,
    Set<String> blockedIds,
    Set<String> skippedIds,
    Set<String> connectedIds,
  ) {
    final id = _extractPeerIdFromMap(m);
    if (id.isEmpty) return true;
    if (blockedIds.contains(id)) return true;
    for (final key in [
      'status',
      'match_status',
      'action',
      'my_decision',
      'peer_decision',
    ]) {
      final val = (m[key] ?? '').toString().toLowerCase().trim();
      if (_skippedStatusValues.contains(val)) return true;
    }
    if (m['both_accepted'] == false || m['connected'] == false) return true;
    final rawDur = m['interaction_duration_seconds'];
    final dur = rawDur is num
        ? rawDur.toInt()
        : (int.tryParse(rawDur?.toString() ?? '') ?? 0);
    final hasBackendInteraction =
        m['p2p_logged'] == true ||
        m['p2p_logged'] == 1 ||
        m['p2p_logged'] == '1' ||
        (m['p2p_meeting_id']?.toString().trim().isNotEmpty ?? false) ||
        dur > 0;
    if (!hasBackendInteraction &&
        skippedIds.contains(id) &&
        !connectedIds.contains(id)) {
      return true;
    }
    return false;
  }

  Map<String, dynamic> _mergePeerDurationFields(
    Map<String, dynamic> target,
    Map<String, dynamic>? prev,
  ) {
    final copy = Map<String, dynamic>.from(target);
    final nextDurRaw = copy['interaction_duration_seconds'];
    final nextDur = nextDurRaw is num
        ? nextDurRaw.toInt()
        : (int.tryParse(nextDurRaw?.toString() ?? '') ?? 0);
    final prevDurRaw = prev?['interaction_duration_seconds'];
    final prevDur = prevDurRaw is num
        ? prevDurRaw.toInt()
        : (int.tryParse(prevDurRaw?.toString() ?? '') ?? 0);
    final effectiveDur = nextDur > 0 ? nextDur : prevDur;
    if (effectiveDur > 0) {
      copy['interaction_duration_seconds'] = effectiveDur;
      copy['p2p_logged'] =
          effectiveDur >= PeerProfileEntity.minQualifyingCallSeconds;
    }
    return copy;
  }

  Future<void> _removePeerFromCachedEventHistory(
    String eventId,
    String peerId,
  ) async {
    final cleanEventId = eventId.trim();
    final cleanPeerId = peerId.trim();
    if (cleanEventId.isEmpty || cleanPeerId.isEmpty) return;
    try {
      final existingList = await _getCachedHistory();
      bool changed = false;
      final updatedList = <Map<String, dynamic>>[];

      for (final entry in existingList) {
        final evId = (entry['event_id'] ?? entry['id'] ?? entry['_id'] ?? '')
            .toString();
        if (evId != cleanEventId) {
          updatedList.add(entry);
          continue;
        }
        changed = true;
        final copy = Map<String, dynamic>.from(entry);
        List<Map<String, dynamic>> filterRawList(dynamic raw) {
          if (raw is! List) return <Map<String, dynamic>>[];
          final out = <Map<String, dynamic>>[];
          for (final item in raw) {
            if (item is Map) {
              final m = Map<String, dynamic>.from(item);
              if (_extractPeerIdFromMap(m) != cleanPeerId) {
                out.add(m);
              }
            }
          }
          return out;
        }

        final topFiltered = filterRawList(copy['interacted_peers']);
        final summaryMap = copy['summary'] is Map
            ? Map<String, dynamic>.from(copy['summary'] as Map)
            : <String, dynamic>{};
        final summaryFiltered = filterRawList(summaryMap['interacted_peers']);
        final finalPeers = topFiltered.isNotEmpty
            ? topFiltered
            : summaryFiltered;

        if (finalPeers.isEmpty) {
          continue;
        }

        copy['interacted_peers'] = finalPeers;
        copy['peers_met_count'] = finalPeers.length;
        copy['rounds_completed'] = finalPeers.length;
        copy['total_interactions_count'] = finalPeers.length;
        if (summaryMap.isNotEmpty) {
          summaryMap['interacted_peers'] = finalPeers;
          summaryMap['rounds_completed'] = finalPeers.length;
          summaryMap['total_interactions_count'] = finalPeers.length;
          copy['summary'] = summaryMap;
        }
        updatedList.add(copy);
      }

      if (changed) {
        await _saveCachedHistory(updatedList);
      }
    } catch (_) {}
  }

  Future<void> _upsertSessionHistoryFromMatch(
    String eventId,
    SpeedNetworkingMatchModel match, {
    dynamic rawInteractedPeers,
  }) async {
    if (eventId.isEmpty) return;
    final blockedIds = await _getBlockedPeerIds();
    var skippedIds = await _getSkippedPeerIdsForEvent(eventId);
    var connectedIds = await _getConnectedPeerIdsForEvent(eventId);

    final excludedRawIds = <String>{};
    if (rawInteractedPeers is List) {
      for (final item in rawInteractedPeers) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          if (_isPeerMapSkippedOrInvalid(
            m,
            blockedIds,
            skippedIds,
            connectedIds,
          )) {
            final pid = _extractPeerIdFromMap(m);
            if (pid.isNotEmpty) excludedRawIds.add(pid);
          }
        }
      }
    }

    final normalizedMatchStatus = match.matchStatus.toLowerCase().trim();
    final isConfirmedInCall =
        (match.bothAccepted ||
            normalizedMatchStatus == 'in_call' ||
            normalizedMatchStatus == 'connected') &&
        !match.isWaiting &&
        normalizedMatchStatus != 'preview' &&
        !_skippedStatusValues.contains(normalizedMatchStatus) &&
        match.peerDecision.toLowerCase().trim() != 'skip' &&
        match.myDecision.toLowerCase().trim() != 'skip';

    if (isConfirmedInCall &&
        match.peer != null &&
        match.peer!.id.isNotEmpty &&
        !blockedIds.contains(match.peer!.id)) {
      await _markPeerConnectedForEvent(eventId, match.peer!.id);
      skippedIds = await _getSkippedPeerIdsForEvent(eventId);
      connectedIds = await _getConnectedPeerIdsForEvent(eventId);
    }

    final peers = <String, PeerProfileModel>{};
    for (final p in match.interactedPeers) {
      if (p.id.isNotEmpty &&
          !blockedIds.contains(p.id) &&
          !excludedRawIds.contains(p.id) &&
          (!skippedIds.contains(p.id) || connectedIds.contains(p.id))) {
        peers[p.id] = p;
      }
    }
    if (isConfirmedInCall &&
        match.peer != null &&
        match.peer!.id.isNotEmpty &&
        !blockedIds.contains(match.peer!.id)) {
      peers[match.peer!.id] = match.peer!;
    }

    try {
      final knownMeta = await _getKnownEventsMeta();
      final meta = knownMeta[eventId] ?? <String, dynamic>{};
      final existingList = await _getCachedHistory();
      final existingIdx = existingList.indexWhere(
        (e) =>
            (e['event_id']?.toString() ?? e['id']?.toString() ?? '') == eventId,
      );

      final mergedPeers = <String, Map<String, dynamic>>{};
      if (existingIdx >= 0) {
        final prev = existingList[existingIdx];
        final prevSummary = prev['summary'] is Map
            ? prev['summary'] as Map
            : null;
        final prevPeers =
            prevSummary?['interacted_peers'] ?? prev['interacted_peers'];
        if (prevPeers is List) {
          for (final item in prevPeers) {
            if (item is Map) {
              final m = Map<String, dynamic>.from(item);
              if (!_isPeerMapSkippedOrInvalid(
                m,
                blockedIds,
                skippedIds,
                connectedIds,
              )) {
                final pid = _extractPeerIdFromMap(m);
                if (pid.isNotEmpty) mergedPeers[pid] = m;
              }
            }
          }
        }
      }
      for (final p in peers.values) {
        mergedPeers[p.id] = _mergePeerDurationFields(
          p.toJson(),
          mergedPeers[p.id],
        );
      }

      final peersJsonList = mergedPeers.values.toList();
      if (peersJsonList.isEmpty) {
        if (existingIdx >= 0) {
          existingList.removeAt(existingIdx);
          await _saveCachedHistory(existingList);
        }
        return;
      }
      final roundsCompleted = peersJsonList.length;
      final nowIso = DateTime.now().toIso8601String();
      final title = match.title.isNotEmpty
          ? match.title
          : (meta['title']?.toString() ?? 'Speed Networking Event');
      final startTime = meta['actual_start_time']?.toString().isNotEmpty == true
          ? meta['actual_start_time'].toString()
          : (meta['scheduled_start_time']?.toString().isNotEmpty == true
                ? meta['scheduled_start_time'].toString()
                : nowIso);

      final record = <String, dynamic>{
        'id': eventId,
        'event_id': eventId,
        'title': title,
        'actual_start_time': startTime,
        'scheduled_start_time':
            meta['scheduled_start_time']?.toString() ?? startTime,
        'rounds_completed': roundsCompleted,
        'total_rounds': match.totalRounds,
        'peers_met_count': peersJsonList.length,
        'total_interactions_count': peersJsonList.length,
        'interacted_peers': peersJsonList,
        'summary': {
          'completed': match.completed,
          'has_met_all_peers': match.hasMetAllPeers,
          'message': match.message,
          'total_rounds': match.totalRounds,
          'rounds_completed': roundsCompleted,
          'total_interactions_count': peersJsonList.length,
          'interacted_peers': peersJsonList,
        },
      };

      if (existingIdx >= 0) {
        existingList[existingIdx] = record;
      } else {
        existingList.insert(0, record);
      }
      await _saveCachedHistory(existingList);
    } catch (_) {}
  }

  Future<void> _upsertSessionHistoryFromSummary(
    String eventId,
    SpeedNetworkingSummaryModel summary,
  ) async {
    if (eventId.isEmpty) return;

    try {
      final blockedIds = await _getBlockedPeerIds();
      final skippedIds = await _getSkippedPeerIdsForEvent(eventId);
      final connectedIds = await _getConnectedPeerIdsForEvent(eventId);
      final knownMeta = await _getKnownEventsMeta();
      final meta = knownMeta[eventId] ?? <String, dynamic>{};
      final existingList = await _getCachedHistory();
      final existingIdx = existingList.indexWhere(
        (e) =>
            (e['event_id']?.toString() ?? e['id']?.toString() ?? '') == eventId,
      );

      final mergedPeers = <String, Map<String, dynamic>>{};
      if (existingIdx >= 0) {
        final prev = existingList[existingIdx];
        final prevSummary = prev['summary'] is Map
            ? prev['summary'] as Map
            : null;
        final prevPeers =
            prevSummary?['interacted_peers'] ?? prev['interacted_peers'];
        if (prevPeers is List) {
          for (final item in prevPeers) {
            if (item is Map) {
              final m = Map<String, dynamic>.from(item);
              if (!_isPeerMapSkippedOrInvalid(
                m,
                blockedIds,
                skippedIds,
                connectedIds,
              )) {
                final pid = _extractPeerIdFromMap(m);
                if (pid.isNotEmpty) mergedPeers[pid] = m;
              }
            }
          }
        }
      }
      for (final p in summary.interactedPeers) {
        final hasBackendInteraction =
            p.p2pLogged ||
            (p.p2pMeetingId?.trim().isNotEmpty == true) ||
            p.interactionDurationSeconds > 0;
        if (p.id.isNotEmpty &&
            !blockedIds.contains(p.id) &&
            (hasBackendInteraction ||
                !skippedIds.contains(p.id) ||
                connectedIds.contains(p.id))) {
          mergedPeers[p.id] = _mergePeerDurationFields(
            p.toJson(),
            mergedPeers[p.id],
          );
        }
      }

      final peersJsonList = mergedPeers.values.toList();
      if (peersJsonList.isEmpty) {
        if (existingIdx >= 0) {
          existingList.removeAt(existingIdx);
          await _saveCachedHistory(existingList);
        }
        return;
      }
      final roundsCompleted = peersJsonList.length;
      final nowIso = DateTime.now().toIso8601String();
      final prevItem = existingIdx >= 0 ? existingList[existingIdx] : null;
      final title = meta['title']?.toString().isNotEmpty == true
          ? meta['title'].toString()
          : (prevItem?['title']?.toString().isNotEmpty == true
                ? prevItem!['title'].toString()
                : 'Speed Networking Event');
      final startTime = meta['actual_start_time']?.toString().isNotEmpty == true
          ? meta['actual_start_time'].toString()
          : (meta['scheduled_start_time']?.toString().isNotEmpty == true
                ? meta['scheduled_start_time'].toString()
                : (prevItem?['actual_start_time']?.toString().isNotEmpty == true
                      ? prevItem!['actual_start_time'].toString()
                      : nowIso));

      final record = <String, dynamic>{
        'id': eventId,
        'event_id': eventId,
        'title': title,
        'actual_start_time': startTime,
        'scheduled_start_time':
            meta['scheduled_start_time']?.toString() ?? startTime,
        'rounds_completed': roundsCompleted,
        'total_rounds': summary.totalRounds,
        'peers_met_count': summary.peersMetCount ?? peersJsonList.length,
        'total_interactions_count': peersJsonList.length,
        if (summary.qualifyingPeersCount != null)
          'qualifying_peers_count': summary.qualifyingPeersCount,
        if (summary.lifeImpactEarned != null)
          'life_impact_earned': summary.lifeImpactEarned,
        if (summary.coinsEarned != null) 'coins_earned': summary.coinsEarned,
        'interacted_peers': peersJsonList,
        'summary': {
          'completed': summary.completed,
          'has_met_all_peers': summary.hasMetAllPeers,
          'message': summary.message,
          'total_rounds': summary.totalRounds,
          'rounds_completed': roundsCompleted,
          'peers_met_count': summary.peersMetCount ?? peersJsonList.length,
          'total_interactions_count': peersJsonList.length,
          if (summary.qualifyingPeersCount != null)
            'qualifying_peers_count': summary.qualifyingPeersCount,
          if (summary.lifeImpactEarned != null)
            'life_impact_earned': summary.lifeImpactEarned,
          if (summary.coinsEarned != null) 'coins_earned': summary.coinsEarned,
          'interacted_peers': peersJsonList,
        },
      };

      if (existingIdx >= 0) {
        existingList[existingIdx] = record;
      } else {
        existingList.insert(0, record);
      }
      await _saveCachedHistory(existingList);
    } catch (_) {}
  }

  @override
  Future<SpeedNetworkingEventModel?> getActiveEvent() {
    final inFlight = _inFlightActiveEventFuture;
    if (inFlight != null) {
      return inFlight;
    }
    late final Future<SpeedNetworkingEventModel?> future;
    future = _fetchActiveEvent().whenComplete(() {
      if (identical(_inFlightActiveEventFuture, future)) {
        _inFlightActiveEventFuture = null;
      }
    });
    _inFlightActiveEventFuture = future;
    return future;
  }

  Future<SpeedNetworkingEventModel?> _fetchActiveEvent() async {
    final response = await dioClient.dio.get(
      ApiEndpoints.speedNetworkingActiveEvent,
      queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
      options: Options(
        headers: const {
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
        },
      ),
    );

    if (response.data != null && response.data is Map<String, dynamic>) {
      final json = response.data as Map<String, dynamic>;
      final rawData = json['data'];
      if (rawData != null && rawData is Map<String, dynamic>) {
        final rawModel = SpeedNetworkingEventModel.fromJson(rawData);
        final occId = _extractOccurrenceIdFromJson(rawData, rawModel.id);
        final model = await _enrichModelRegistration(
          rawModel,
          occurrenceId: occId,
        );
        await _saveKnownEventMeta(model, occurrenceId: occId);
        return model;
      }
    }
    return null;
  }

  @override
  Future<SpeedNetworkingEventModel?> getEventDetails(String eventId) async {
    // 1. Primary: Speed Networking specific detail endpoint
    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.speedNetworkingEventDetails(eventId),
        queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
      );

      if (response.data != null && response.data is Map<String, dynamic>) {
        final json = response.data as Map<String, dynamic>;
        final rawData = json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
        final rawModel = SpeedNetworkingEventModel.fromJson(rawData);
        final occId = _extractOccurrenceIdFromJson(rawData, eventId);
        final model = await _enrichModelRegistration(
          rawModel,
          occurrenceId: occId,
        );
        await _saveKnownEventMeta(model, occurrenceId: occId);
        return model;
      }
    } catch (_) {}

    // 2. Fallback: General Event Detail endpoint (/events/{eventId})
    try {
      final evResp = await dioClient.dio.get(
        ApiEndpoints.privateEventDetail(eventId),
        queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
      );
      if (evResp.data != null && evResp.data is Map<String, dynamic>) {
        final json = evResp.data as Map<String, dynamic>;
        final rawData = json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
        final rawModel = SpeedNetworkingEventModel.fromJson(rawData);
        final occId = _extractOccurrenceIdFromJson(rawData, eventId);
        final model = await _enrichModelRegistration(
          rawModel,
          occurrenceId: occId,
        );
        await _saveKnownEventMeta(model, occurrenceId: occId);
        return model;
      }
    } catch (_) {}

    // 3. Fallback: Search in /events/all if specific event detail endpoint failed
    try {
      final allResp = await dioClient.dio.get(
        ApiEndpoints.eventsAll,
        queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
      );
      if (allResp.data is Map) {
        final inner = (allResp.data as Map)['data'];
        final candidates = <Map<String, dynamic>>[];
        if (inner is Map) {
          for (final key in [
            'live_events',
            'today_events',
            'upcoming_events',
            'past_events',
            'live',
            'today',
            'upcoming',
            'past',
          ]) {
            if (inner[key] is List) {
              for (final item in (inner[key] as List).whereType<Map>()) {
                candidates.add(Map<String, dynamic>.from(item));
              }
            }
          }
        } else if (inner is List) {
          for (final item in inner.whereType<Map>()) {
            candidates.add(Map<String, dynamic>.from(item));
          }
        }
        for (final item in candidates) {
          final eid = (item['event_id'] ?? item['id'] ?? '').toString();
          final oid = (item['occurrence_id'] ?? '').toString();
          if (eid == eventId || (oid.isNotEmpty && oid == eventId)) {
            final rawModel = SpeedNetworkingEventModel.fromJson(item);
            final model = await _enrichModelRegistration(
              rawModel,
              occurrenceId: oid,
            );
            await _saveKnownEventMeta(model, occurrenceId: oid);
            return model;
          }
        }
      }
    } catch (_) {}

    return null;
  }

  @override
  Future<SpeedNetworkingMatchModel> joinEvent(String eventId) async {
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.speedNetworkingJoin(eventId),
      );

      final json = response.data as Map<String, dynamic>;
      final rawData = json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : json;

      if (json['status'] != null && rawData['status'] == null) {
        rawData['status'] = json['status'];
      }
      if (json['requires_payment'] != null &&
          rawData['requires_payment'] == null) {
        rawData['requires_payment'] = json['requires_payment'];
      }
      if (json['message'] != null && rawData['message'] == null) {
        rawData['message'] = json['message'];
      }

      final match = SpeedNetworkingMatchModel.fromJson(rawData);
      await _upsertSessionHistoryFromMatch(
        eventId,
        match,
        rawInteractedPeers:
            rawData['interacted_peers'] ??
            rawData['peers_met'] ??
            json['interacted_peers'] ??
            json['peers_met'],
      );
      PeersEventBus.instance.emit(const SpeedNetworkingEventChangedBusEvent());
      return match;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map<String, dynamic>) {
        final json = e.response!.data as Map<String, dynamic>;
        return SpeedNetworkingMatchModel.fromJson(json);
      }
      rethrow;
    }
  }

  @override
  Future<bool> verifyPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final payload = {
      'razorpay_order_id': razorpayOrderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_signature': razorpaySignature,
    };

    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.speedNetworkingVerifyPayment(eventId),
        data: payload,
      );

      if (response.data != null && response.data is Map<String, dynamic>) {
        final json = response.data as Map<String, dynamic>;
        final isSuccess =
            json['success'] == true || json['status'] == 'success';
        final data = json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : null;
        final isPaid =
            data?['is_paid'] == true ||
            data?['payment_status'] == 'paid' ||
            data?['can_join'] == true;
        if (isSuccess && (isPaid || data == null)) {
          await _markEventRegisteredInCache(eventId, hasPaid: true);
          PeersEventBus.instance.emit(
            const SpeedNetworkingEventChangedBusEvent(),
          );
          return true;
        }
      }
    } catch (_) {
      // Fallback 1: Event payment verify endpoint
      try {
        final evVerify = await dioClient.dio.post(
          ApiEndpoints.eventPaymentVerify(eventId),
          data: payload,
        );
        if (evVerify.statusCode == 200 || evVerify.statusCode == 201) {
          await _markEventRegisteredInCache(eventId, hasPaid: true);
          PeersEventBus.instance.emit(
            const SpeedNetworkingEventChangedBusEvent(),
          );
          return true;
        }
      } catch (_) {}

      // Fallback 2: Registration Razorpay verify endpoint if registrationId is cached
      try {
        final known = await _getKnownEventsMeta();
        final regId = known[eventId]?['registration_id']?.toString() ?? '';
        if (regId.isNotEmpty) {
          final regVerify = await dioClient.dio.post(
            ApiEndpoints.eventRazorpayVerify(regId),
            data: payload,
          );
          if (regVerify.statusCode == 200 || regVerify.statusCode == 201) {
            await _markEventRegisteredInCache(eventId, hasPaid: true);
            PeersEventBus.instance.emit(
              const SpeedNetworkingEventChangedBusEvent(),
            );
            return true;
          }
        }
      } catch (_) {}
    }
    return false;
  }

  Future<Map<String, dynamic>?> _fetchFallbackRazorpayOrder(
    String eventId,
  ) async {
    try {
      final orderResp = await dioClient.dio.post(
        ApiEndpoints.eventPaymentOrder(eventId),
        data: const <String, dynamic>{},
      );
      if (orderResp.data is Map<String, dynamic>) {
        final map = orderResp.data as Map<String, dynamic>;
        final inner = map['data'] is Map<String, dynamic>
            ? map['data'] as Map<String, dynamic>
            : map;
        if (inner['razorpay'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(inner['razorpay'] as Map);
        }
        if (inner['order_id'] != null || inner['razorpay_order_id'] != null) {
          return {
            'order_id': (inner['order_id'] ?? inner['razorpay_order_id'])
                .toString(),
            if (inner['key_id'] != null ||
                inner['key'] != null ||
                inner['razorpay_key'] != null)
              'key_id':
                  (inner['key_id'] ?? inner['key'] ?? inner['razorpay_key'])
                      .toString(),
            if (inner['amount'] != null) 'amount': inner['amount'],
          };
        }
      }
    } catch (_) {}

    try {
      final joinResp = await dioClient.dio.post(
        ApiEndpoints.speedNetworkingJoin(eventId),
      );
      if (joinResp.data is Map<String, dynamic>) {
        final map = joinResp.data as Map<String, dynamic>;
        final inner = map['data'] is Map<String, dynamic>
            ? map['data'] as Map<String, dynamic>
            : map;
        if (inner['razorpay'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(inner['razorpay'] as Map);
        }
        if (map['razorpay'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(map['razorpay'] as Map);
        }
      }
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final map = e.response!.data as Map<String, dynamic>;
        final inner = map['data'] is Map<String, dynamic>
            ? map['data'] as Map<String, dynamic>
            : map;
        if (inner['razorpay'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(inner['razorpay'] as Map);
        }
        if (map['razorpay'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(map['razorpay'] as Map);
        }
      }
    } catch (_) {}

    return null;
  }

  Future<Map<String, dynamic>> _finalizeRegisterResponse(
    String eventId,
    Map<String, dynamic> respMap, {
    String? occurrenceId,
  }) async {
    final result = Map<String, dynamic>.from(respMap);
    final innerData = result['data'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(result['data'] as Map)
        : result;
    final regId = (innerData['registration_id'] ?? innerData['id'])?.toString();

    final known = await _getKnownEventsMeta();
    final isKnownPaid =
        known[eventId]?['is_paid'] == true &&
        known[eventId]?['has_paid'] != true;

    final requiresPay =
        result['requires_payment'] == true ||
        result['payment_required'] == true ||
        innerData['requires_payment'] == true ||
        innerData['payment_required'] == true ||
        innerData['status']?.toString().toLowerCase() == 'pending_payment' ||
        isKnownPaid;

    if (requiresPay) {
      // Save registration_id/occurrence_id if present, but DO NOT mark is_registered = true before payment
      if (regId != null && regId.isNotEmpty) {
        final map = await _getKnownEventsMeta();
        final prev =
            map[eventId] ??
            <String, dynamic>{'id': eventId, 'event_id': eventId};
        prev['registration_id'] = regId;
        if (occurrenceId != null && occurrenceId.isNotEmpty) {
          prev['occurrence_id'] = occurrenceId;
        }
        map[eventId] = prev;
        await _cache.set(AppCacheBoxes.appCacheBox, _knownEventsCacheKey, map);
      }

      if (innerData['razorpay'] is! Map &&
          result['razorpay'] is! Map &&
          innerData['razorpay_order_id'] == null &&
          innerData['order_id'] == null) {
        final rz = await _fetchFallbackRazorpayOrder(eventId);
        if (rz != null) {
          innerData['razorpay'] = rz;
          innerData['requires_payment'] = true;
          result['data'] = innerData;
          result['requires_payment'] = true;
        }
      }
      return result;
    }

    await _markEventRegisteredInCache(
      eventId,
      occurrenceId: occurrenceId,
      registrationId: regId,
    );
    PeersEventBus.instance.emit(const SpeedNetworkingEventChangedBusEvent());
    return result;
  }

  Future<String> _resolveOccurrenceIdForEvent(String eventId) async {
    try {
      final known = await _getKnownEventsMeta();
      final cachedOcc =
          known[eventId]?['occurrence_id']?.toString().trim() ?? '';
      if (cachedOcc.isNotEmpty && cachedOcc != eventId) {
        return cachedOcc;
      }
    } catch (_) {}

    try {
      final res = await dioClient.dio.get(
        ApiEndpoints.privateEventDetail(eventId),
      );
      final data = res.data;
      if (data is Map<String, dynamic>) {
        final inner = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final occ = _extractOccurrenceIdFromJson(inner, eventId);
        if (occ.isNotEmpty) return occ;
      }
    } catch (_) {}

    try {
      final allResp = await dioClient.dio.get(ApiEndpoints.eventsAll);
      if (allResp.data is Map) {
        final inner = (allResp.data as Map)['data'];
        if (inner is Map) {
          for (final key in [
            'live_events',
            'today_events',
            'upcoming_events',
            'live',
            'today',
            'upcoming',
          ]) {
            if (inner[key] is List) {
              for (final item in (inner[key] as List).whereType<Map>()) {
                final eid = (item['event_id'] ?? item['id'] ?? '').toString();
                final oid = (item['occurrence_id'] ?? '').toString().trim();
                if (eid == eventId && oid.isNotEmpty && oid != eventId) {
                  return oid;
                }
              }
            }
          }
        }
      }
    } catch (_) {}

    return '';
  }

  @override
  Future<Map<String, dynamic>> registerEvent(String eventId) async {
    // 1. Primary: Speed Networking dedicated register endpoint
    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.speedNetworkingRegister(eventId),
      );
      final respMap = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'success': true};
      return await _finalizeRegisterResponse(eventId, respMap);
    } on DioException catch (primaryError) {
      if (ActivityLimitsService.isLimitError(primaryError)) rethrow;
      // If backend returned 409 Conflict / 422 "already registered", check if paid or free
      final status = primaryError.response?.statusCode;
      final errMsg =
          primaryError.response?.data?.toString().toLowerCase() ?? '';
      if (status == 409 || errMsg.contains('already registered')) {
        return await _finalizeRegisterResponse(eventId, {
          'success': true,
          'already_registered': true,
        });
      }

      // 2. Fallback: Standard Event Occurrence / Event Registration endpoints
      final occId = await _resolveOccurrenceIdForEvent(eventId);
      final fallbackCalls = <Future<Response<dynamic>> Function()>[
        if (occId.isNotEmpty)
          () => dioClient.dio.post(
            ApiEndpoints.eventRegister(eventId, occId),
            data: const {'source': 'app'},
          ),
        () => dioClient.dio.post(
          ApiEndpoints.eventRegister(eventId, ''),
          data: const {'source': 'app'},
        ),
        () => dioClient.dio.post(
          ApiEndpoints.eventAttend(eventId),
          data: const <String, dynamic>{},
        ),
        () => dioClient.dio.post(ApiEndpoints.speedNetworkingJoin(eventId)),
      ];

      DioException lastError = primaryError;
      for (final call in fallbackCalls) {
        try {
          final resp = await call();
          final respMap = resp.data is Map<String, dynamic>
              ? resp.data as Map<String, dynamic>
              : <String, dynamic>{'success': true};
          return await _finalizeRegisterResponse(
            eventId,
            respMap,
            occurrenceId: occId,
          );
        } on DioException catch (e) {
          final s = e.response?.statusCode;
          final msg = e.response?.data?.toString().toLowerCase() ?? '';
          if (s == 409 ||
              msg.contains('already registered') ||
              msg.contains('already attending')) {
            return await _finalizeRegisterResponse(eventId, {
              'success': true,
              'already_registered': true,
            }, occurrenceId: occId);
          }
          lastError = e;
        } catch (_) {}
      }

      throw lastError;
    }
  }

  @override
  Future<SpeedNetworkingHeartbeatModel> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  }) async {
    final body = <String, dynamic>{};
    if (userStatus != null && userStatus.isNotEmpty) {
      body['user_status'] = userStatus;
    }
    if (breakRemainingSeconds != null) {
      body['break_remaining_seconds'] = breakRemainingSeconds;
    }

    final response = await dioClient.dio.post(
      ApiEndpoints.speedNetworkingHeartbeat(eventId),
      data: body.isNotEmpty ? body : null,
    );

    final json = response.data as Map<String, dynamic>;
    final hb = SpeedNetworkingHeartbeatModel.fromJson(json);
    if (hb.match != null) {
      final rawMatch =
          json['data'] is Map && (json['data'] as Map)['match'] is Map
          ? (json['data'] as Map)['match'] as Map
          : (json['match'] is Map ? json['match'] as Map : json);
      await _upsertSessionHistoryFromMatch(
        eventId,
        hb.match!,
        rawInteractedPeers:
            rawMatch['interacted_peers'] ?? rawMatch['peers_met'],
      );
    }
    return hb;
  }

  @override
  Future<SpeedNetworkingMatchModel> getNextMatch(String eventId) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.speedNetworkingNextMatch(eventId),
    );

    final json = response.data as Map<String, dynamic>;
    final rawData = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final match = SpeedNetworkingMatchModel.fromJson(rawData);
    await _upsertSessionHistoryFromMatch(
      eventId,
      match,
      rawInteractedPeers:
          rawData['interacted_peers'] ??
          rawData['peers_met'] ??
          json['interacted_peers'] ??
          json['peers_met'],
    );
    return match;
  }

  @override
  Future<SpeedNetworkingMatchModel?> submitMatchAction({
    required String eventId,
    required String action,
    required String peerId,
    String? channelId,
    String? matchId,
    String? reason,
    String? idempotencyKey,
  }) async {
    final normalizedAction = action.toLowerCase().trim();
    if (normalizedAction == 'skip' || normalizedAction == 'block') {
      await _markPeerSkippedForEvent(eventId, peerId);
      await _removePeerFromCachedEventHistory(eventId, peerId);
    }

    try {
      final resolvedKey = (idempotencyKey != null && idempotencyKey.isNotEmpty)
          ? idempotencyKey
          : '${eventId}_${matchId ?? channelId ?? peerId}_$normalizedAction';
      final body = <String, dynamic>{
        'action': action,
        'peer_id': peerId,
        'idempotency_key': resolvedKey,
        if (channelId != null && channelId.isNotEmpty) 'channel_id': channelId,
        if (matchId != null && matchId.isNotEmpty) 'match_id': matchId,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      };
      Response<dynamic>? response;
      if (normalizedAction == 'extend') {
        final extendData = <String, dynamic>{
          'action': 'extend',
          if (matchId != null && matchId.isNotEmpty) 'match_id': matchId,
          if (channelId != null && channelId.isNotEmpty)
            'channel_id': channelId,
          if (peerId.isNotEmpty) 'peer_id': peerId,
          'idempotency_key': resolvedKey,
        };
        try {
          response = await dioClient.dio.post(
            ApiEndpoints.speedNetworkingExtend(eventId),
            data: extendData,
            options: Options(headers: {'Idempotency-Key': resolvedKey}),
          );
        } on DioException catch (e) {
          if (ActivityLimitsService.isLimitError(e)) rethrow;
          final status = e.response?.statusCode;
          final errData = e.response?.data;
          if (status == 409 && errData is Map<String, dynamic>) {
            final code = errData['code']?.toString() ?? '';
            final parsed = SpeedNetworkingMatchModel.fromJson(errData);
            if (code == 'connection_expired' || code == 'connection_inactive') {
              return SpeedNetworkingMatchModel.fromJson({
                ...errData,
                'match_status': 'expired',
                'can_extend': false,
              });
            }
            return parsed;
          }
          // Try matchAction as fallback for extend
          try {
            response = await dioClient.dio.post(
              ApiEndpoints.speedNetworkingMatchAction(eventId),
              data: extendData,
              options: Options(headers: {'Idempotency-Key': resolvedKey}),
            );
          } catch (error) {
            if (ActivityLimitsService.isLimitError(error)) rethrow;
            // Both endpoints failed or backend has single-extend limit.
            // Client allows self-authoritative multi-extend!
            final fallbackExpiry = DateTime.now().toUtc().add(
              const Duration(seconds: 60),
            );
            return SpeedNetworkingMatchModel.fromJson({
              'event_id': eventId,
              'channel_id': channelId ?? '',
              'match_id': matchId,
              'match_status': 'in_call',
              'both_accepted': true,
              'can_extend': true,
              'extension_used': true,
              'remaining_seconds': 60,
              'call_expires_at': fallbackExpiry.toIso8601String(),
              'server_time': DateTime.now().toUtc().toIso8601String(),
            });
          }
        }
      } else {
        response = await dioClient.dio.post(
          ApiEndpoints.speedNetworkingMatchAction(eventId),
          data: body,
          options: Options(headers: {'Idempotency-Key': resolvedKey}),
        );
      }
      if (response != null && response.data is Map<String, dynamic>) {
        final json = response.data as Map<String, dynamic>;
        final inner = json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
        final hasMatchData =
            inner.containsKey('channel_id') ||
            inner.containsKey('match_status') ||
            inner.containsKey('both_accepted') ||
            inner.containsKey('peer') ||
            inner.containsKey('is_waiting') ||
            inner.containsKey('completed') ||
            inner.containsKey('has_met_all_peers') ||
            inner.containsKey('call_expires_at') ||
            inner.containsKey('expires_at') ||
            inner.containsKey('remaining_seconds');
        if (hasMatchData) {
          final enrichedJson = Map<String, dynamic>.from(json);
          final innerMap = enrichedJson['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(enrichedJson['data'] as Map)
              : enrichedJson;
          if ((innerMap['channel_id'] == null ||
                  innerMap['channel_id'].toString().isEmpty) &&
              channelId != null &&
              channelId.isNotEmpty) {
            innerMap['channel_id'] = channelId;
          }
          if (normalizedAction == 'extend') {
            final ms = innerMap['match_status']?.toString().toLowerCase();
            if (ms == null || ms.isEmpty || ms == 'success') {
              innerMap['match_status'] = 'in_call';
              innerMap['both_accepted'] = true;
            }
            if (innerMap['can_extend'] == null) {
              final count =
                  (innerMap['extensions_count'] ??
                  innerMap['extend_count'] ??
                  1);
              final maxLimit =
                  (innerMap['max_extend_limit'] ??
                  innerMap['max_extensions'] ??
                  5);
              innerMap['can_extend'] = count < maxLimit;
            }
          }
          if (enrichedJson['data'] is Map) {
            enrichedJson['data'] = innerMap;
          }
          final match = SpeedNetworkingMatchModel.fromJson(enrichedJson);
          if (normalizedAction == 'skip' || normalizedAction == 'block') {
            return match;
          }
          final statusLower = match.matchStatus.toLowerCase().trim();
          if ((normalizedAction == 'connect' ||
                  statusLower == 'in_call' ||
                  statusLower == 'connected') &&
              (match.bothAccepted ||
                  statusLower == 'in_call' ||
                  statusLower == 'connected') &&
              !match.isWaiting &&
              statusLower != 'preview') {
            await _markPeerConnectedForEvent(eventId, peerId);
          }
          await _upsertSessionHistoryFromMatch(
            eventId,
            match,
            rawInteractedPeers:
                inner['interacted_peers'] ??
                inner['peers_met'] ??
                json['interacted_peers'] ??
                json['peers_met'],
          );
          return match;
        }
      }
      if (normalizedAction == 'extend') {
        final fallbackExpiry = DateTime.now().toUtc().add(
          const Duration(seconds: 60),
        );
        return SpeedNetworkingMatchModel.fromJson({
          'event_id': eventId,
          'channel_id': channelId ?? '',
          'match_id': matchId,
          'match_status': 'in_call',
          'both_accepted': true,
          'can_extend': true,
          'extension_used': true,
          'remaining_seconds': 60,
          'call_expires_at': fallbackExpiry.toIso8601String(),
          'server_time': DateTime.now().toUtc().toIso8601String(),
        });
      }
    } catch (error) {
      if (ActivityLimitsService.isLimitError(error)) rethrow;
      // Backend endpoint may not be deployed yet; fallback continues cleanly.
      if (normalizedAction == 'extend') {
        final fallbackExpiry = DateTime.now().toUtc().add(
          const Duration(seconds: 60),
        );
        return SpeedNetworkingMatchModel.fromJson({
          'event_id': eventId,
          'channel_id': channelId ?? '',
          'match_id': matchId,
          'match_status': 'in_call',
          'both_accepted': true,
          'can_extend': true,
          'extension_used': true,
          'remaining_seconds': 60,
          'call_expires_at': fallbackExpiry.toIso8601String(),
          'server_time': DateTime.now().toUtc().toIso8601String(),
        });
      }
    }
    return null;
  }

  @override
  Future<List<PeerProfileModel>> getBlockedPeers() async {
    final cachedIds = <String>[];
    final cachedMeta = <String, Map<String, dynamic>>{};
    try {
      final rawIds = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeerIdsCacheKey,
      );
      if (rawIds is List) {
        for (final item in rawIds) {
          final s = item?.toString().trim() ?? '';
          if (s.isNotEmpty && !cachedIds.contains(s)) cachedIds.add(s);
        }
      }
      final rawMeta = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeersMetaCacheKey,
      );
      if (rawMeta is Map) {
        for (final entry in rawMeta.entries) {
          if (entry.value is Map) {
            cachedMeta[entry.key.toString()] = Map<String, dynamic>.from(
              entry.value as Map,
            );
          }
        }
      }
    } catch (_) {}

    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.speedNetworkingBlockedPeers,
      );
      final raw = response.data;
      List<dynamic>? apiList;
      if (raw is List) {
        apiList = raw;
      } else if (raw is Map) {
        final data = raw['data'];
        if (data is List) {
          apiList = data;
        } else if (data is Map) {
          final candidate =
              data['blocked_peers'] ?? data['peers'] ?? data['items'];
          if (candidate is List) apiList = candidate;
        } else {
          final candidate =
              raw['blocked_peers'] ?? raw['peers'] ?? raw['items'];
          if (candidate is List) apiList = candidate;
        }
      }

      if (apiList != null) {
        final syncedIds = <String>[];
        final syncedMeta = <String, Map<String, dynamic>>{};
        final result = <PeerProfileModel>[];

        for (final item in apiList.whereType<Map>()) {
          final map = Map<String, dynamic>.from(item);
          final nestedPeer = map['blocked_peer'] is Map
              ? Map<String, dynamic>.from(map['blocked_peer'] as Map)
              : (map['peer'] is Map
                    ? Map<String, dynamic>.from(map['peer'] as Map)
                    : map);
          final model = PeerProfileModel.fromJson(nestedPeer);
          if (model.id.isNotEmpty) {
            syncedIds.add(model.id);
            syncedMeta[model.id] = model.toJson()..['synced'] = true;
            result.add(model);
          }
        }

        // Preserve any locally blocked entries that failed to sync to backend yet
        for (final localId in cachedIds) {
          if (!syncedMeta.containsKey(localId) &&
              cachedMeta[localId]?['synced'] == false) {
            syncedIds.add(localId);
            final localMap = cachedMeta[localId]!;
            syncedMeta[localId] = localMap;
            result.add(PeerProfileModel.fromJson(localMap));
          }
        }

        await _cache.set(
          AppCacheBoxes.appCacheBox,
          _blockedPeerIdsCacheKey,
          syncedIds,
        );
        await _cache.set(
          AppCacheBoxes.appCacheBox,
          _blockedPeersMetaCacheKey,
          syncedMeta,
        );
        return result;
      }
    } catch (_) {
      // Fallback to local Hive cache when offline or backend endpoint is not yet live.
    }

    return cachedIds.map((id) {
      final meta = cachedMeta[id];
      if (meta != null) {
        return PeerProfileModel.fromJson(meta);
      }
      return PeerProfileModel.fromJson({'id': id, 'name': 'Peer'});
    }).toList();
  }

  @override
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileModel? peerProfile,
  }) async {
    final cleanId = peerId.trim();
    if (cleanId.isEmpty) return;

    bool synced = false;
    try {
      await dioClient.dio.post(
        ApiEndpoints.speedNetworkingBlockedPeers,
        data: <String, dynamic>{
          'peer_id': cleanId,
          if (eventId != null && eventId.isNotEmpty) 'event_id': eventId,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      );
      synced = true;
    } catch (_) {
      // Still persist locally so matching filters it immediately.
    }

    try {
      final rawIds = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeerIdsCacheKey,
      );
      final ids = <String>[];
      if (rawIds is List) {
        for (final item in rawIds) {
          final s = item?.toString().trim() ?? '';
          if (s.isNotEmpty && !ids.contains(s)) ids.add(s);
        }
      }
      if (!ids.contains(cleanId)) {
        ids.add(cleanId);
      }
      await _cache.set(AppCacheBoxes.appCacheBox, _blockedPeerIdsCacheKey, ids);

      final rawMeta = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeersMetaCacheKey,
      );
      final metaMap = rawMeta is Map
          ? Map<String, dynamic>.from(rawMeta)
          : <String, dynamic>{};
      final profileJson = peerProfile != null
          ? peerProfile.toJson()
          : <String, dynamic>{'id': cleanId, 'name': 'Peer'};
      profileJson['blocked_at'] = DateTime.now().toIso8601String();
      profileJson['synced'] = synced;
      metaMap[cleanId] = profileJson;
      await _cache.set(
        AppCacheBoxes.appCacheBox,
        _blockedPeersMetaCacheKey,
        metaMap,
      );
    } catch (_) {}
    PeersEventBus.instance.emit(PeerBlockedEvent(peerId: cleanId));
  }

  @override
  Future<void> unblockPeer(String peerId) async {
    final cleanId = peerId.trim();
    if (cleanId.isEmpty) return;

    try {
      final rawIds = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeerIdsCacheKey,
      );
      final ids = <String>[];
      if (rawIds is List) {
        for (final item in rawIds) {
          final s = item?.toString().trim() ?? '';
          if (s.isNotEmpty && s != cleanId) ids.add(s);
        }
      }
      await _cache.set(AppCacheBoxes.appCacheBox, _blockedPeerIdsCacheKey, ids);

      final rawMeta = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _blockedPeersMetaCacheKey,
      );
      if (rawMeta is Map) {
        final metaMap = Map<String, dynamic>.from(rawMeta);
        metaMap.remove(cleanId);
        await _cache.set(
          AppCacheBoxes.appCacheBox,
          _blockedPeersMetaCacheKey,
          metaMap,
        );
      }
    } catch (_) {}

    try {
      await dioClient.dio.delete(
        ApiEndpoints.speedNetworkingUnblockPeer(cleanId),
      );
    } catch (_) {}
    PeersEventBus.instance.emit(PeerUnblockedEvent(peerId: cleanId));
  }

  @override
  Future<void> leaveEvent(String eventId) async {
    await dioClient.dio.post(ApiEndpoints.speedNetworkingLeave(eventId));
    PeersEventBus.instance.emit(const SpeedNetworkingEventChangedBusEvent());
  }

  Future<Map<String, String>> _getCachedMeetingNotes() async {
    try {
      final raw = await _cache.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _meetingNotesCacheKey,
      );
      if (raw is Map) {
        return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    } catch (_) {}
    return {};
  }

  String _meetingNotesKey(String eventId, String peerId) =>
      eventId.isNotEmpty ? '${eventId}_$peerId' : peerId;

  @override
  Future<SpeedNetworkingSummaryModel> getSummary(String eventId) async {
    final Response<dynamic> response;
    try {
      response = await dioClient.dio.get(
        ApiEndpoints.speedNetworkingSummary(eventId),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        // Deleted on the server: forget it locally so History stops showing it.
        await _removeEventFromCachedHistory(eventId);
        final err = e.error;
        throw err is ApiException
            ? err
            : const ApiException(
                message: 'Speed Collaboration event not found.',
                statusCode: 404,
              );
      }
      rethrow;
    }

    final json = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final dataMap = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final blockedIds = await _getBlockedPeerIds();
    final skippedIds = await _getSkippedPeerIdsForEvent(eventId);
    final connectedIds = await _getConnectedPeerIdsForEvent(eventId);
    final rawPeersCandidate =
        dataMap['interacted_peers'] ??
        dataMap['peers_met'] ??
        json['interacted_peers'] ??
        json['peers_met'];
    final excludedRawIds = <String>{};
    if (rawPeersCandidate is List) {
      for (final item in rawPeersCandidate) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          if (_isPeerMapSkippedOrInvalid(
            m,
            blockedIds,
            skippedIds,
            connectedIds,
          )) {
            final pid = _extractPeerIdFromMap(m);
            if (pid.isNotEmpty) excludedRawIds.add(pid);
          }
        }
      }
    }

    final summary = SpeedNetworkingSummaryModel.fromJson(json);
    final cachedNotes = await _getCachedMeetingNotes();
    final filteredPeers = summary.interactedPeers.where((p) {
      if (p.id.isEmpty) return false;
      if (blockedIds.contains(p.id) || excludedRawIds.contains(p.id)) {
        return false;
      }
      final hasBackendInteraction =
          p.p2pLogged ||
          (p.p2pMeetingId?.trim().isNotEmpty == true) ||
          p.interactionDurationSeconds > 0;
      if (!hasBackendInteraction &&
          skippedIds.contains(p.id) &&
          !connectedIds.contains(p.id)) {
        return false;
      }
      return true;
    }).toList();

    final enrichedPeers = filteredPeers.map((p) {
      if (p.meetingNotes?.trim().isNotEmpty == true) return p;
      final local =
          cachedNotes[_meetingNotesKey(eventId, p.id)] ?? cachedNotes[p.id];
      if (local == null || local.trim().isEmpty) return p;
      return PeerProfileModel(
        id: p.id,
        name: p.name,
        designation: p.designation,
        company: p.company,
        avatarUrl: p.avatarUrl,
        city: p.city,
        bio: p.bio,
        industry: p.industry,
        skills: p.skills,
        connectionStatus: p.connectionStatus,
        impactScore: p.impactScore,
        creativeUrl: p.creativeUrl,
        p2pMeetingId: p.p2pMeetingId,
        p2pLogged: p.p2pLogged,
        round: p.round,
        interactionDurationSeconds: p.interactionDurationSeconds,
        meetingNotes: local,
        isFollowing: p.isFollowing,
      );
    }).toList();
    final enrichedSummary = SpeedNetworkingSummaryModel(
      completed: summary.completed,
      hasMetAllPeers: summary.hasMetAllPeers,
      message: summary.message,
      totalRounds: summary.totalRounds,
      roundsCompleted: summary.roundsCompleted > 0
          ? summary.roundsCompleted
          : enrichedPeers.length,
      totalInteractionsCount: summary.totalInteractionsCount > 0
          ? summary.totalInteractionsCount
          : enrichedPeers.length,
      qualifyingPeersCount: summary.qualifyingPeersCount,
      lifeImpactEarned: summary.lifeImpactEarned,
      coinsEarned: summary.coinsEarned,
      peersMetCount: summary.peersMetCount,
      interactedPeers: enrichedPeers,
    );
    await _upsertSessionHistoryFromSummary(eventId, enrichedSummary);
    return enrichedSummary;
  }

  @override
  Future<void> saveMeetingNotes({
    required String eventId,
    required String peerId,
    required String notes,
    String? p2pMeetingId,
  }) async {
    final cleanPeerId = peerId.trim();
    final cleanEventId = eventId.trim();
    final cleanNotes = notes.trim();
    if (cleanPeerId.isEmpty) return;

    int cachedDuration = 0;
    try {
      final cached = await _getCachedMeetingNotes();
      if (cleanNotes.isEmpty) {
        cached.remove(_meetingNotesKey(cleanEventId, cleanPeerId));
        cached.remove(cleanPeerId);
      } else {
        cached[_meetingNotesKey(cleanEventId, cleanPeerId)] = cleanNotes;
        cached[cleanPeerId] = cleanNotes;
      }
      await _cache.set(
        AppCacheBoxes.appCacheBox,
        _meetingNotesCacheKey,
        cached,
      );

      final historyList = await _getCachedHistory();
      bool historyChanged = false;
      for (final item in historyList) {
        final itemEventId =
            (item['event_id'] ?? item['id'] ?? item['_id'] ?? '').toString();
        if (cleanEventId.isNotEmpty && itemEventId != cleanEventId) continue;
        final rawPeers = item['interacted_peers'];
        if (rawPeers is List) {
          for (final p in rawPeers) {
            if (p is Map &&
                (p['id'] ?? p['peer_id'])?.toString() == cleanPeerId) {
              final d = p['interaction_duration_seconds'];
              if (d is num && d.toInt() > cachedDuration) {
                cachedDuration = d.toInt();
              }
              p['meeting_notes'] = cleanNotes;
              p['notes'] = cleanNotes;
              historyChanged = true;
            }
          }
        }
        if (item['summary'] is Map) {
          final summaryMap = item['summary'] as Map;
          final sPeers = summaryMap['interacted_peers'];
          if (sPeers is List) {
            for (final p in sPeers) {
              if (p is Map &&
                  (p['id'] ?? p['peer_id'])?.toString() == cleanPeerId) {
                final d = p['interaction_duration_seconds'];
                if (d is num && d.toInt() > cachedDuration) {
                  cachedDuration = d.toInt();
                }
                p['meeting_notes'] = cleanNotes;
                p['notes'] = cleanNotes;
                historyChanged = true;
              }
            }
          }
        }
      }
      if (historyChanged) {
        await _saveCachedHistory(historyList);
      }
    } catch (_) {}

    if (cleanEventId.isNotEmpty) {
      try {
        await dioClient.dio.post(
          ApiEndpoints.speedNetworkingCompleteP2p(cleanEventId),
          data: <String, dynamic>{
            'peer_id': cleanPeerId,
            if (p2pMeetingId != null && p2pMeetingId.isNotEmpty)
              'p2p_meeting_id': p2pMeetingId,
            'meeting_place': 'Speed Networking',
            'place': 'Speed Networking',
            'location': 'Speed Networking',
            'notes': cleanNotes,
            'remarks': cleanNotes,
            'meeting_notes': cleanNotes,
            if (cachedDuration > 0)
              'interaction_duration_seconds': cachedDuration,
            'log_p2p':
                cachedDuration == 0 ||
                cachedDuration >= PeerProfileEntity.minQualifyingCallSeconds,
          },
        );
      } catch (_) {}
    }
  }

  List<Map<String, dynamic>> _extractHistoryListFromResponse(dynamic rawBody) {
    if (rawBody == null) return [];
    if (rawBody is List) {
      return rawBody
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (rawBody is Map) {
      final json = Map<String, dynamic>.from(rawBody);
      final data = json['data'];
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (data is Map) {
        final dataMap = Map<String, dynamic>.from(data);
        final nestedCandidates = [
          dataMap['data'],
          dataMap['history'],
          dataMap['events'],
          dataMap['sessions'],
          dataMap['items'],
          dataMap['records'],
          dataMap['past_events'],
        ];
        for (final candidate in nestedCandidates) {
          if (candidate is List) {
            return candidate
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
      final topCandidates = [
        json['history'],
        json['events'],
        json['sessions'],
        json['items'],
        json['records'],
      ];
      for (final candidate in topCandidates) {
        if (candidate is List) {
          return candidate
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return [];
  }

  @override
  Future<SpeedNetworkingHistoryPageModel> getHistory({
    int page = 1,
    int perPage = 15,
  }) async {
    // One request for the requested page only. Per-event summaries are NOT
    // fetched here: the history screen loads them lazily after the list shows.
    List<Map<String, dynamic>> apiItems = [];
    dynamic responseBody;
    var apiSucceeded = false;
    final candidateEndpoints = <String>[
      ApiEndpoints.speedNetworkingHistory,
      '/speed-networking/my-history',
      '/speed-networking/events/history',
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        final response = await dioClient.dio.get(
          endpoint,
          queryParameters: {'page': page, 'per_page': perPage},
        );
        responseBody = response.data;
        apiItems = _extractHistoryListFromResponse(response.data);
        apiSucceeded = true;
        break;
      } catch (_) {
        // Try the next candidate endpoint, then the offline cache.
      }
    }

    final cachedItems = await _getCachedHistory();
    final mergedById = <String, Map<String, dynamic>>{};

    for (final item in apiItems) {
      final eventSub = item['event'] is Map ? item['event'] as Map : null;
      final id =
          (item['event_id'] ??
                  item['id'] ??
                  item['_id'] ??
                  eventSub?['id'] ??
                  eventSub?['event_id'])
              ?.toString() ??
          '';
      if (id.isNotEmpty) {
        mergedById[id] = item;
      } else {
        mergedById['api_${mergedById.length}'] = item;
      }
    }

    final useCacheAsSource = !apiSucceeded && page == 1;
    for (final cached in cachedItems) {
      final id =
          (cached['event_id'] ?? cached['id'] ?? cached['_id'])?.toString() ??
          '';
      if (id.isEmpty) continue;
      if (!mergedById.containsKey(id)) {
        // Offline only: a successful API page is the source of truth. The
        // cache can hold sessions recorded on this phone that the server has
        // no meetings for, so it must not add cards when online.
        if (useCacheAsSource) mergedById[id] = cached;
      } else {
        // Enrich API item with cached peers if API list item omitted interacted_peers
        final existing = mergedById[id]!;
        final existingSummary = existing['summary'] is Map
            ? Map<String, dynamic>.from(existing['summary'] as Map)
            : <String, dynamic>{};
        final existingPeers =
            existingSummary['interacted_peers'] ?? existing['interacted_peers'];
        if (existingPeers is! List || existingPeers.isEmpty) {
          final cachedSummary = cached['summary'] is Map
              ? Map<String, dynamic>.from(cached['summary'] as Map)
              : <String, dynamic>{};
          final cachedPeers =
              cachedSummary['interacted_peers'] ?? cached['interacted_peers'];
          if (cachedPeers is List && cachedPeers.isNotEmpty) {
            existing['interacted_peers'] = cachedPeers;
            existingSummary['interacted_peers'] = cachedPeers;
            existing['summary'] = existingSummary;
          }
        }
      }
    }

    final notesMap = await _getCachedMeetingNotes();
    final blockedIds = await _getBlockedPeerIds();
    final result = <Map<String, dynamic>>[];

    for (final rawEntry in mergedById.values) {
      final entry = Map<String, dynamic>.from(rawEntry);
      final eventSub = entry['event'] is Map ? entry['event'] as Map : null;
      final evId =
          (entry['event_id'] ??
                  entry['id'] ??
                  entry['_id'] ??
                  eventSub?['id'] ??
                  eventSub?['event_id'] ??
                  '')
              .toString();
      final skippedIds = await _getSkippedPeerIdsForEvent(evId);
      final connectedIds = await _getConnectedPeerIdsForEvent(evId);

      final summaryMap = entry['summary'] is Map
          ? Map<String, dynamic>.from(entry['summary'] as Map)
          : <String, dynamic>{};

      List<Map<String, dynamic>> filterAndDeduplicatePeers(dynamic rawList) {
        if (rawList is! List) return <Map<String, dynamic>>[];
        final byId = <String, Map<String, dynamic>>{};
        for (final item in rawList) {
          if (item is Map) {
            final p = Map<String, dynamic>.from(item);
            if (_isPeerMapSkippedOrInvalid(
              p,
              blockedIds,
              skippedIds,
              connectedIds,
            )) {
              continue;
            }
            final pid = _extractPeerIdFromMap(p);
            if (pid.isEmpty) continue;
            final existingNote =
                (p['meeting_notes'] ?? p['notes'] ?? p['remarks'])?.toString();
            if (existingNote == null || existingNote.trim().isEmpty) {
              final saved =
                  notesMap[_meetingNotesKey(evId, pid)] ?? notesMap[pid];
              if (saved != null && saved.trim().isNotEmpty) {
                p['meeting_notes'] = saved;
              }
            }
            byId[pid] = p;
          }
        }
        return byId.values.toList();
      }

      final topFiltered = filterAndDeduplicatePeers(
        entry['interacted_peers'] ?? entry['peers_met'] ?? entry['peers'],
      );
      final summaryFiltered = filterAndDeduplicatePeers(
        summaryMap['interacted_peers'] ??
            summaryMap['peers_met'] ??
            summaryMap['peers'],
      );
      final mergedPeersMap = <String, Map<String, dynamic>>{};
      for (final p in summaryFiltered) {
        mergedPeersMap[_extractPeerIdFromMap(p)] = p;
      }
      for (final p in topFiltered) {
        mergedPeersMap[_extractPeerIdFromMap(p)] = p;
      }
      int? parseInt(dynamic v) => v == null
          ? null
          : (v is num ? v.toInt() : int.tryParse(v.toString()));
      final finalPeers = mergedPeersMap.values.toList();
      final reportedCount =
          parseInt(entry['peers_met_count']) ??
          parseInt(summaryMap['peers_met_count']) ??
          parseInt(entry['rounds_completed']) ??
          parseInt(summaryMap['rounds_completed']) ??
          parseInt(entry['total_interactions_count']) ??
          parseInt(summaryMap['total_interactions_count']) ??
          0;
      // Keep an item that arrived with no peer data at all: the screen loads
      // its summary lazily. Drop one whose peers were all filtered out
      // (skipped/blocked), and offline cache entries without data.
      final arrivedWithPeerData = [
        entry['interacted_peers'],
        entry['peers_met'],
        entry['peers'],
        summaryMap['interacted_peers'],
        summaryMap['peers_met'],
        summaryMap['peers'],
      ].any((v) => v is List && v.isNotEmpty);
      final awaitsSummary = !useCacheAsSource && !arrivedWithPeerData;
      if (finalPeers.isEmpty && reportedCount <= 0 && !awaitsSummary) {
        continue;
      }

      if (finalPeers.isNotEmpty) {
        entry['interacted_peers'] = finalPeers;
        entry['peers_met_count'] = finalPeers.length;
        entry['rounds_completed'] = finalPeers.length;
        entry['total_interactions_count'] = finalPeers.length;
        if (summaryMap.isNotEmpty) {
          summaryMap['interacted_peers'] = finalPeers;
          summaryMap['rounds_completed'] = finalPeers.length;
          summaryMap['total_interactions_count'] = finalPeers.length;
          entry['summary'] = summaryMap;
        }
      }
      result.add(entry);
    }

    if (page == 1) {
      result.sort((a, b) => _historySortDate(b).compareTo(_historySortDate(a)));
    }

    if (!apiSucceeded) {
      return SpeedNetworkingHistoryPageModel(
        items: result,
        page: page,
        hasMore: false,
      );
    }

    final pageModel = SpeedNetworkingHistoryPageModel.fromResponse(
      responseBody,
      items: result,
      requestedPage: page,
      perPage: perPage,
    );
    await _cacheHistoryPage(result, replaceAll: page == 1 && !pageModel.hasMore);
    return pageModel;
  }

  static DateTime _historySortDate(Map<String, dynamic> item) {
    final ev = item['event'] is Map ? item['event'] as Map : const {};
    for (final key in const [
      'actual_end_time',
      'ended_at',
      'scheduled_start_time',
      'actual_start_time',
      'start_at',
      'starts_at',
      'created_at',
    ]) {
      final raw = (item[key] ?? ev[key])?.toString();
      final parsed = raw == null ? null : DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<void> _removeEventFromCachedHistory(String eventId) async {
    try {
      final list = await _getCachedHistory();
      final kept = list
          .where(
            (e) =>
                (e['event_id'] ?? e['id'] ?? e['_id'])?.toString() != eventId,
          )
          .toList();
      if (kept.length != list.length) await _saveCachedHistory(kept);
    } catch (_) {}
  }

  /// Upserts a fetched page into the offline history cache. When the server
  /// returned the complete history ([replaceAll]), the cache is replaced so
  /// deleted events are pruned.
  Future<void> _cacheHistoryPage(
    List<Map<String, dynamic>> items, {
    required bool replaceAll,
  }) async {
    if (replaceAll) {
      await _saveCachedHistory(items);
      return;
    }
    String idOf(Map<String, dynamic> e) =>
        (e['event_id'] ?? e['id'] ?? e['_id'])?.toString() ?? '';
    final byId = <String, Map<String, dynamic>>{
      for (final e in await _getCachedHistory())
        if (idOf(e).isNotEmpty) idOf(e): e,
    };
    for (final e in items) {
      if (idOf(e).isNotEmpty) byId[idOf(e)] = e;
    }
    await _saveCachedHistory(byId.values.toList());
  }
}
