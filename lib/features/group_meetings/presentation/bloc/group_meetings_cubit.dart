import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../../domain/usecases/get_group_meetings_usecase.dart';

class GroupMeetingsState extends Equatable {
  final List<GroupMeetingEntity> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;

  const GroupMeetingsState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.error,
  });

  @override
  List<Object?> get props => [items, isLoading, isLoadingMore, hasMore, error];
}

/// One tab of the Group Meeting screen.
class GroupMeetingsCubit extends Cubit<GroupMeetingsState> {
  final GetGroupMeetingsUseCase _get;
  final GroupMeetingTab tab;
  int _page = 1;

  /// Raised by every reload, so an older answer is dropped.
  int _load = 0;

  GroupMeetingsCubit({
    required GetGroupMeetingsUseCase getMeetings,
    required this.tab,
  }) : _get = getMeetings,
       super(const GroupMeetingsState());

  Future<void> load() async {
    final load = ++_load;
    emit(GroupMeetingsState(items: state.items, hasMore: state.hasMore));
    try {
      final page = await _get(tab);
      if (isClosed || load != _load) return;
      _page = 1;
      emit(
        GroupMeetingsState(
          items: page.items,
          hasMore: page.hasMore,
          isLoading: false,
        ),
      );
    } catch (e, st) {
      if (isClosed || load != _load) return;
      emit(
        GroupMeetingsState(
          items: state.items,
          hasMore: state.hasMore,
          isLoading: false,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final load = _load;
    final items = state.items;
    emit(
      GroupMeetingsState(
        items: items,
        hasMore: true,
        isLoading: false,
        isLoadingMore: true,
      ),
    );
    try {
      final page = await _get(tab, page: _page + 1);
      if (isClosed || load != _load) return;
      _page++;
      final known = items.map((m) => m.id).toSet();
      emit(
        GroupMeetingsState(
          items: [...items, ...page.items.where((m) => !known.contains(m.id))],
          hasMore: page.hasMore,
          isLoading: false,
        ),
      );
    } catch (_) {
      // Scrolling again retries.
      if (isClosed || load != _load) return;
      emit(GroupMeetingsState(items: items, hasMore: true, isLoading: false));
    }
  }
}
