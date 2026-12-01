import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/speed_networking_summary_entity.dart';
import '../../domain/usecases/get_speed_networking_history_usecase.dart';
import '../../domain/usecases/get_speed_networking_summary_usecase.dart';
import '../utils/speed_networking_history_metrics.dart';
import 'speed_networking_history_state.dart';

/// Speed Collaboration history: shows the list first, then fills in missing
/// per-event summaries in the background (a few at a time), with pagination.
class SpeedNetworkingHistoryCubit extends Cubit<SpeedNetworkingHistoryState> {
  final GetSpeedNetworkingHistoryUseCase getHistory;
  final GetSpeedNetworkingSummaryUseCase getSummary;

  static const int perPage = 15;
  static const int _parallelSummaries = 3;

  /// Bumped on every reload so stale background work is ignored.
  int _generation = 0;

  SpeedNetworkingHistoryCubit({
    required this.getHistory,
    required this.getSummary,
  }) : super(const SpeedNetworkingHistoryState());

  Future<void> load() async {
    final gen = ++_generation;
    if (state.items.isEmpty) {
      emit(state.copyWith(status: SpeedNetworkingHistoryStatus.loading));
    }
    try {
      final result = await getHistory(page: 1, perPage: perPage);
      if (isClosed || gen != _generation) return;
      emit(
        SpeedNetworkingHistoryState(
          status: SpeedNetworkingHistoryStatus.success,
          items: result.items,
          page: result.page,
          hasMore: result.hasMore,
          totals: result.totals,
        ),
      );
      await _loadSummaries(result.items, gen);
    } catch (_) {
      if (isClosed || gen != _generation) return;
      emit(
        state.copyWith(
          status: state.items.isEmpty
              ? SpeedNetworkingHistoryStatus.failure
              : SpeedNetworkingHistoryStatus.success,
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore ||
        state.isLoadingMore ||
        state.status != SpeedNetworkingHistoryStatus.success) {
      return;
    }
    final gen = _generation;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await getHistory(page: state.page + 1, perPage: perPage);
      if (isClosed || gen != _generation) return;
      final known = state.items
          .map(SpeedNetworkingHistoryMetrics.eventId)
          .toSet();
      final fresh = result.items
          .where(
            (i) => !known.contains(SpeedNetworkingHistoryMetrics.eventId(i)),
          )
          .toList();
      emit(
        state.copyWith(
          items: [...state.items, ...fresh],
          page: result.page,
          hasMore: result.hasMore,
          isLoadingMore: false,
          totals: result.totals,
        ),
      );
      await _loadSummaries(fresh, gen);
    } catch (_) {
      // Keep hasMore so scrolling again retries this page.
      if (!isClosed) emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _loadSummaries(List<Map<String, dynamic>> items, int gen) async {
    final ids = items
        .where(SpeedNetworkingHistoryMetrics.needsSummary)
        .map(SpeedNetworkingHistoryMetrics.eventId)
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isNotEmpty) {
      emit(
        state.copyWith(loadingSummaryIds: {...state.loadingSummaryIds, ...ids}),
      );
      var next = 0;
      Future<void> worker() async {
        while (next < ids.length) {
          await _loadSummary(ids[next++], gen);
        }
      }

      await Future.wait(
        List.generate(
          math.min(_parallelSummaries, ids.length),
          (_) => worker(),
        ),
      );
    }
    // A page whose sessions were all empty or deleted: fetch the next one.
    if (!isClosed &&
        gen == _generation &&
        state.visibleItems.isEmpty &&
        state.hasMore) {
      await loadMore();
    }
  }

  Future<void> _loadSummary(String eventId, int gen) async {
    SpeedNetworkingSummaryEntity? summary;
    var deleted = false;
    try {
      summary = await getSummary(eventId).timeout(const Duration(seconds: 10));
    } on ApiException catch (e) {
      deleted = e.statusCode == 404;
    } catch (_) {}
    if (isClosed || gen != _generation) return;

    final items = <Map<String, dynamic>>[];
    for (final item in state.items) {
      if (SpeedNetworkingHistoryMetrics.eventId(item) != eventId) {
        items.add(item);
      } else if (!deleted) {
        items.add(
          summary == null
              ? item
              : SpeedNetworkingHistoryMetrics.withSummary(item, summary),
        );
      }
    }
    emit(
      state.copyWith(
        items: items,
        loadingSummaryIds: state.loadingSummaryIds.difference({eventId}),
      ),
    );
  }
}
