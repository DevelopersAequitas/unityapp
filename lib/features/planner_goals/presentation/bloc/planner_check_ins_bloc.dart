import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_check_in_entity.dart';
import '../../domain/usecases/get_planner_check_ins_usecase.dart';

enum PlannerCheckInsStatus { initial, loading, success, failure }

class PlannerCheckInsState extends Equatable {
  final PlannerCheckInsStatus status;
  final List<PlannerCheckInEntity> items;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;
  final bool isRefreshing;

  const PlannerCheckInsState({
    this.status = PlannerCheckInsStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isRefreshing = false,
  });

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasMore,
    isLoadingMore,
    errorMessage,
    isRefreshing,
  ];
}

sealed class PlannerCheckInsEvent {
  const PlannerCheckInsEvent();
}

class PlannerCheckInsRequested extends PlannerCheckInsEvent {
  final bool refresh;

  const PlannerCheckInsRequested({this.refresh = false});
}

class PlannerCheckInsLoadMore extends PlannerCheckInsEvent {
  const PlannerCheckInsLoadMore();
}

/// Records across every goal, newest first, for the Check-ins view.
class PlannerCheckInsBloc
    extends Bloc<PlannerCheckInsEvent, PlannerCheckInsState> {
  final GetPlannerCheckInsUseCase getCheckIns;

  PlannerCheckInsBloc({required this.getCheckIns})
    : super(const PlannerCheckInsState()) {
    on<PlannerCheckInsRequested>(_onRequested);
    on<PlannerCheckInsLoadMore>(_onLoadMore);
  }

  Future<void> _onRequested(
    PlannerCheckInsRequested event,
    Emitter<PlannerCheckInsState> emit,
  ) async {
    final keep = event.refresh && state.items.isNotEmpty;
    emit(
      keep
          ? _copy(isRefreshing: true)
          : const PlannerCheckInsState(status: PlannerCheckInsStatus.loading),
    );
    try {
      final r = await getCheckIns();
      emit(
        _copy(
          status: PlannerCheckInsStatus.success,
          items: r.items,
          page: r.page,
          hasMore: r.hasMore,
        ),
      );
    } catch (e, st) {
      emit(
        keep
            ? _copy()
            : _copy(
                status: PlannerCheckInsStatus.failure,
                errorMessage: AppErrorHandler.getDisplayMessage(e, st),
              ),
      );
    }
  }

  Future<void> _onLoadMore(
    PlannerCheckInsLoadMore event,
    Emitter<PlannerCheckInsState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(_copy(isLoadingMore: true));
    try {
      final r = await getCheckIns(page: state.page + 1);
      emit(
        _copy(
          items: [...state.items, ...r.items],
          page: r.page,
          hasMore: r.hasMore,
        ),
      );
    } catch (_) {
      emit(_copy());
    }
  }

  PlannerCheckInsState _copy({
    PlannerCheckInsStatus? status,
    List<PlannerCheckInEntity>? items,
    int? page,
    bool? hasMore,
    bool isLoadingMore = false,
    String? errorMessage,
    bool isRefreshing = false,
  }) {
    return PlannerCheckInsState(
      status: status ?? state.status,
      items: items ?? state.items,
      page: page ?? state.page,
      hasMore: hasMore ?? state.hasMore,
      isLoadingMore: isLoadingMore,
      errorMessage: errorMessage,
      isRefreshing: isRefreshing,
    );
  }
}
