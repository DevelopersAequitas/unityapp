import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/network/api_exception.dart';
import 'package:unity_app/features/speed_networking/data/models/speed_networking_history_page_model.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_history_page_entity.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_summary_entity.dart';
import 'package:unity_app/features/speed_networking/domain/repositories/speed_networking_repository.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_speed_networking_history_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_speed_networking_summary_usecase.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_history_cubit.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_history_state.dart';
import 'package:unity_app/features/speed_networking/presentation/utils/speed_networking_history_metrics.dart';

class _FakeHistory implements GetSpeedNetworkingHistoryUseCase {
  final Map<int, SpeedNetworkingHistoryPageEntity> pages;
  final List<int> requested = [];
  _FakeHistory(this.pages);

  @override
  SpeedNetworkingRepository get repository => throw UnimplementedError();

  @override
  Future<SpeedNetworkingHistoryPageEntity> call({int page = 1, int perPage = 15}) async {
    requested.add(page);
    return pages[page]!;
  }
}

class _FakeSummary implements GetSpeedNetworkingSummaryUseCase {
  final Map<String, Completer<SpeedNetworkingSummaryEntity>> pending = {};
  final List<String> requested = [];

  @override
  SpeedNetworkingRepository get repository => throw UnimplementedError();

  @override
  Future<SpeedNetworkingSummaryEntity> call(String eventId) {
    requested.add(eventId);
    return pending.putIfAbsent(eventId, Completer.new).future;
  }

  void complete(String id, int qualifying) => pending[id]!.complete(
        SpeedNetworkingSummaryEntity(
          completed: true,
          hasMetAllPeers: false,
          message: '',
          totalRounds: qualifying,
          roundsCompleted: qualifying,
          totalInteractionsCount: qualifying,
          qualifyingPeersCount: qualifying,
          lifeImpactEarned: qualifying,
          coinsEarned: qualifying * 3000,
          peersMetCount: qualifying,
          interactedPeers: const [],
        ),
      );

  void notFound(String id) => pending[id]!.completeError(
        const ApiException(message: 'Speed Collaboration event not found.', statusCode: 404),
      );
}

Map<String, dynamic> _ev(String id, {int? peers}) => {
      'event_id': id,
      'title': 'Event $id',
      if (peers != null) 'peers_met_count': peers,
    };

SpeedNetworkingHistoryPageEntity _page(int page, List<Map<String, dynamic>> items, {required bool hasMore}) =>
    SpeedNetworkingHistoryPageEntity(items: items, page: page, hasMore: hasMore);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('shows the list before summaries load, then fills them in (max 3 at a time)', () async {
    final summary = _FakeSummary();
    final cubit = SpeedNetworkingHistoryCubit(
      getHistory: _FakeHistory({
        1: _page(1, [_ev('a', peers: 2), _ev('b'), _ev('c'), _ev('d'), _ev('e')], hasMore: false),
      }),
      getSummary: summary,
    );

    unawaited(cubit.load());
    await _settle();

    expect(cubit.state.status, SpeedNetworkingHistoryStatus.success);
    expect(cubit.state.visibleItems.map(SpeedNetworkingHistoryMetrics.eventId),
        ['a', 'b', 'c', 'd', 'e']);
    expect(cubit.state.loadingSummaryIds, {'b', 'c', 'd', 'e'});
    expect(summary.requested, ['b', 'c', 'd'], reason: 'item a already has counts; 3 in parallel');

    summary.complete('b', 1);
    await _settle();
    expect(summary.requested, ['b', 'c', 'd', 'e']);
    final b = cubit.state.items.firstWhere((i) => i['event_id'] == 'b');
    expect(SpeedNetworkingHistoryMetrics.meetsCount(b), 1);
    expect(SpeedNetworkingHistoryMetrics.coins(b), 3000);
    expect(cubit.state.isSummaryLoading(b), isFalse);

    summary.notFound('c');
    summary.complete('d', 0);
    summary.complete('e', 2);
    await _settle();
    await _settle();

    expect(cubit.state.loadingSummaryIds, isEmpty);
    expect(cubit.state.items.map(SpeedNetworkingHistoryMetrics.eventId), isNot(contains('c')),
        reason: '404 = deleted event, removed');
    expect(cubit.state.visibleItems.map(SpeedNetworkingHistoryMetrics.eventId), ['a', 'b', 'e'],
        reason: 'd had zero meetings, so it is hidden');
    await cubit.close();
  });

  test('loadMore appends the next page and skips duplicates', () async {
    final history = _FakeHistory({
      1: _page(1, [_ev('a', peers: 1), _ev('b', peers: 1)], hasMore: true),
      2: _page(2, [_ev('b', peers: 1), _ev('c', peers: 3)], hasMore: false),
    });
    final cubit = SpeedNetworkingHistoryCubit(getHistory: history, getSummary: _FakeSummary());

    await cubit.load();
    expect(cubit.state.hasMore, isTrue);
    await cubit.loadMore();

    expect(history.requested, [1, 2]);
    expect(cubit.state.items.map(SpeedNetworkingHistoryMetrics.eventId), ['a', 'b', 'c']);
    expect(cubit.state.hasMore, isFalse);
    expect(cubit.state.page, 2);

    await cubit.loadMore();
    expect(history.requested, [1, 2], reason: 'no request past the last page');
    await cubit.close();
  });

  test('page model reads Laravel pagination meta and totals', () {
    final model = SpeedNetworkingHistoryPageModel.fromResponse(
      {
        'data': [],
        'meta': {'current_page': 2, 'last_page': 5, 'per_page': 15, 'total': 70},
        'totals': {
          'sessions_count': 70,
          'peers_met_count': 400,
          'life_impact_earned': 350,
          'coins_earned': 1050000,
        },
      },
      items: const [],
      requestedPage: 2,
      perPage: 15,
    );
    expect(model.page, 2);
    expect(model.hasMore, isTrue);
    expect(model.totals?.peersMet, 400);
    expect(model.totals?.coinsEarned, 1050000);

    final noMeta = SpeedNetworkingHistoryPageModel.fromResponse(
      {'data': []},
      items: List.generate(3, (i) => {'id': '$i'}),
      requestedPage: 1,
      perPage: 15,
    );
    expect(noMeta.hasMore, isFalse, reason: 'fewer items than per_page means last page');
  });
}
