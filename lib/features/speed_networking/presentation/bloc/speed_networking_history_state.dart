import 'package:equatable/equatable.dart';
import '../../domain/entities/speed_networking_history_page_entity.dart';
import '../utils/speed_networking_history_metrics.dart';

enum SpeedNetworkingHistoryStatus { initial, loading, success, failure }

class SpeedNetworkingHistoryState extends Equatable {
  final SpeedNetworkingHistoryStatus status;
  final List<Map<String, dynamic>> items;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// Event ids whose summary is still loading in the background.
  final Set<String> loadingSummaryIds;
  final SpeedNetworkingHistoryTotalsEntity? totals;

  const SpeedNetworkingHistoryState({
    this.status = SpeedNetworkingHistoryStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadingSummaryIds = const {},
    this.totals,
  });

  /// Sessions worth a card: ones with meetings, or still loading their summary.
  List<Map<String, dynamic>> get visibleItems => items
      .where(
        (item) =>
            SpeedNetworkingHistoryMetrics.meetsCount(item) > 0 ||
            loadingSummaryIds.contains(
              SpeedNetworkingHistoryMetrics.eventId(item),
            ),
      )
      .toList();

  bool isSummaryLoading(Map<String, dynamic> item) =>
      loadingSummaryIds.contains(SpeedNetworkingHistoryMetrics.eventId(item));

  SpeedNetworkingHistoryState copyWith({
    SpeedNetworkingHistoryStatus? status,
    List<Map<String, dynamic>>? items,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    Set<String>? loadingSummaryIds,
    SpeedNetworkingHistoryTotalsEntity? totals,
  }) => SpeedNetworkingHistoryState(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadingSummaryIds: loadingSummaryIds ?? this.loadingSummaryIds,
    totals: totals ?? this.totals,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasMore,
    isLoadingMore,
    loadingSummaryIds,
    totals,
  ];
}
