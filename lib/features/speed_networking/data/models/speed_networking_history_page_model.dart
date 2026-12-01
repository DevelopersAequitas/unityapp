import '../../domain/entities/speed_networking_history_page_entity.dart';

/// Parses one `GET /speed-networking/history` page: items, pagination meta
/// and optional all-time totals. Accepts both Laravel shapes:
/// `{data: [...], meta: {...}}` and `{data: {data: [...], current_page, ...}}`.
class SpeedNetworkingHistoryPageModel {
  final List<Map<String, dynamic>> items;
  final int page;
  final bool hasMore;
  final SpeedNetworkingHistoryTotalsEntity? totals;

  const SpeedNetworkingHistoryPageModel({
    required this.items,
    required this.page,
    required this.hasMore,
    this.totals,
  });

  factory SpeedNetworkingHistoryPageModel.fromResponse(
    dynamic body, {
    required List<Map<String, dynamic>> items,
    required int requestedPage,
    required int perPage,
  }) {
    final json = body is Map
        ? Map<String, dynamic>.from(body)
        : <String, dynamic>{};
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : null;
    final meta =
        _map(json['meta']) ??
        _map(data?['meta']) ??
        _map(data?['pagination']) ??
        _map(json['pagination']) ??
        data ??
        json;

    final current = _int(meta['current_page']) ?? requestedPage;
    final last = _int(meta['last_page']);
    final explicitHasMore = meta['has_more'];
    final nextUrl = meta['next_page_url'] ?? _map(json['links'])?['next'];
    final hasMore = explicitHasMore is bool
        ? explicitHasMore
        : last != null
        ? current < last
        : (meta.containsKey('next_page_url') || _map(json['links']) != null)
        ? nextUrl != null
        : items.length >= perPage;

    final t =
        _map(json['totals']) ?? _map(data?['totals']) ?? _map(meta['totals']);
    return SpeedNetworkingHistoryPageModel(
      items: items,
      page: current,
      hasMore: hasMore,
      totals: t == null
          ? null
          : SpeedNetworkingHistoryTotalsEntity(
              sessionsCount: _int(t['sessions_count']) ?? 0,
              peersMet: _int(t['peers_met_count'] ?? t['peers_met']) ?? 0,
              livesImpacted:
                  _int(t['life_impact_earned'] ?? t['lives_impacted']) ?? 0,
              coinsEarned: _int(t['coins_earned']) ?? 0,
            ),
    );
  }

  SpeedNetworkingHistoryPageEntity toEntity() =>
      SpeedNetworkingHistoryPageEntity(
        items: items,
        page: page,
        hasMore: hasMore,
        totals: totals,
      );

  static Map<String, dynamic>? _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  static int? _int(dynamic v) =>
      v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));
}
