import 'dart:math' as math;
import '../../domain/entities/peer_profile_entity.dart';
import '../../domain/entities/speed_networking_summary_entity.dart';

/// Pure readers for one history item (a raw map from the history API or the
/// offline cache), shared by the history cubit and screen.
abstract final class SpeedNetworkingHistoryMetrics {
  static const int coinsPerQualifyingMeeting = 3000;

  static int _int(dynamic v) =>
      v == null ? 0 : (v is num ? v.toInt() : int.tryParse(v.toString()) ?? 0);

  static Map? _summary(Map<String, dynamic> item) =>
      item['summary'] is Map ? item['summary'] as Map : null;

  static List? _peers(Map<String, dynamic> item) {
    final s = _summary(item);
    final raw =
        s?['interacted_peers'] ??
        s?['peers_met'] ??
        s?['peers'] ??
        item['interacted_peers'] ??
        item['peers_met'] ??
        item['peers'];
    return raw is List ? raw : null;
  }

  static String eventId(Map<String, dynamic> item) {
    final ev = item['event'] is Map ? item['event'] as Map : null;
    return (item['event_id'] ??
            item['id'] ??
            item['_id'] ??
            ev?['id'] ??
            ev?['event_id'] ??
            '')
        .toString();
  }

  static int meetsCount(Map<String, dynamic> item) {
    // A server summary loaded by the history screen beats any cached list.
    if (item['summary_loaded'] == true) {
      return _int(_summary(item)?['peers_met_count']);
    }
    final peers = _peers(item);
    if (peers != null) return peers.length;
    final s = _summary(item);
    for (final v in [
      item['peers_met_count'],
      item['peers_count'],
      item['total_peers_met'],
      s?['rounds_completed'],
      s?['peers_met_count'],
      item['rounds_completed'],
      s?['total_interactions_count'],
      item['total_interactions_count'],
    ]) {
      if (_int(v) > 0) return _int(v);
    }
    return 0;
  }

  /// Whether the item lacks the counts needed to render its card, so its
  /// summary should be loaded in the background.
  static bool needsSummary(Map<String, dynamic> item) =>
      item['summary_loaded'] != true && meetsCount(item) == 0;

  static int qualifyingCount(Map<String, dynamic> item) {
    final s = _summary(item);
    final explicit =
        s?['qualifying_peers_count'] ?? item['qualifying_peers_count'];
    if (explicit != null) return _int(explicit);
    final peers = _peers(item);
    if (peers == null) return meetsCount(item);
    var qualified = 0;
    for (final p in peers.whereType<Map>()) {
      final duration = _int(p['interaction_duration_seconds']);
      final unlogged =
          p.containsKey('p2p_logged') &&
          (p['p2p_logged'] == false ||
              p['p2p_logged'] == 0 ||
              p['p2p_logged'] == '0');
      if (duration > 0
          ? duration >= PeerProfileEntity.minQualifyingCallSeconds
          : !unlogged) {
        qualified++;
      }
    }
    return qualified;
  }

  static int impact(Map<String, dynamic> item) {
    final s = _summary(item);
    final explicit = s?['life_impact_earned'] ?? item['life_impact_earned'];
    return explicit != null ? _int(explicit) : qualifyingCount(item);
  }

  static int coins(Map<String, dynamic> item) {
    final qualifying = qualifyingCount(item);
    final calculated = qualifying * coinsPerQualifyingMeeting;
    if (qualifying <= 0 || qualifying < meetsCount(item)) return calculated;
    final s = _summary(item);
    final raw = _int(
      s?['coins_earned'] ??
          (s?['coins'] is Map ? s!['coins']['earned'] : s?['coins']) ??
          item['coins_earned'] ??
          item['coins'],
    );
    return raw > 0 ? math.max(raw, calculated) : calculated;
  }

  /// Returns [item] with the counts from a freshly loaded event summary.
  static Map<String, dynamic> withSummary(
    Map<String, dynamic> item,
    SpeedNetworkingSummaryEntity summary,
  ) {
    final existing = _summary(item);
    final met = summary.interactedPeers.isNotEmpty
        ? summary.interactedPeers.length
        : (summary.peersMetCount ?? summary.roundsCompleted);
    final qualifying =
        summary.qualifyingPeersCount ??
        summary.interactedPeers.where((p) => p.isQualifiedForRewards).length;
    return {
      ...item,
      'summary_loaded': true,
      'summary': {
        if (existing != null) ...Map<String, dynamic>.from(existing),
        'peers_met_count': met,
        'rounds_completed': met,
        'qualifying_peers_count': qualifying,
        'life_impact_earned': summary.lifeImpactEarned ?? qualifying,
        'coins_earned':
            summary.coinsEarned ?? qualifying * coinsPerQualifyingMeeting,
        if (summary.message.trim().isNotEmpty) 'message': summary.message,
      },
    };
  }
}
