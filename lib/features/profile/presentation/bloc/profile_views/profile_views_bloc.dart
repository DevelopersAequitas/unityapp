import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/features/profile/domain/usecases/get_profile_views_usecase.dart';
import 'profile_views_event.dart';
import 'profile_views_state.dart';

class ProfileViewsBloc extends Bloc<ProfileViewsEvent, ProfileViewsState> {
  final GetProfileViewsUseCase getProfileViewsUseCase;

  ProfileViewsBloc({required this.getProfileViewsUseCase})
      : super(const ProfileViewsInitial()) {
    on<LoadProfileViewsEvent>(_onLoadProfileViews);
    on<LoadMoreProfileViewsEvent>(_onLoadMoreProfileViews);
    on<FilterProfileViewsEvent>(_onFilterProfileViews);
  }

  Future<void> _onLoadProfileViews(
    LoadProfileViewsEvent event,
    Emitter<ProfileViewsState> emit,
  ) async {
    if (!event.isRefresh) {
      emit(const ProfileViewsLoading());
    }

    try {
      final response = await getProfileViewsUseCase(page: 1);
      final allViews = response.views;
      final totalViews = response.totalViews > 0 ? response.totalViews : allViews.length;

      final counts = _calculateCounts(allViews);
      final filtered = _applyFilter(
        views: allViews,
        filter: 'All',
        searchQuery: '',
      );

      emit(ProfileViewsLoaded(
        totalViews: totalViews,
        allViews: allViews,
        filteredViews: filtered,
        selectedFilter: 'All',
        searchQuery: '',
        allCount: counts.$1,
        todayCount: counts.$2,
        thisWeekCount: counts.$3,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
        hasMore: response.hasMore,
        isLoadingMore: false,
      ));
    } catch (e) {
      emit(ProfileViewsError(e.toString()));
    }
  }

  Future<void> _onLoadMoreProfileViews(
    LoadMoreProfileViewsEvent event,
    Emitter<ProfileViewsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ProfileViewsLoaded ||
        !currentState.hasMore ||
        currentState.isLoadingMore) {
      return;
    }

    emit(currentState.copyWith(isLoadingMore: true));

    try {
      final nextPage = currentState.currentPage + 1;
      final response = await getProfileViewsUseCase(page: nextPage);

      final existingIds = currentState.allViews.map((e) => e.id).toSet();
      final newItems =
          response.views.where((e) => !existingIds.contains(e.id)).toList();
      final updatedAllViews = [...currentState.allViews, ...newItems];

      final counts = _calculateCounts(updatedAllViews);
      final filtered = _applyFilter(
        views: updatedAllViews,
        filter: currentState.selectedFilter,
        searchQuery: currentState.searchQuery,
      );

      emit(currentState.copyWith(
        totalViews: response.totalViews > 0 ? response.totalViews : updatedAllViews.length,
        allViews: updatedAllViews,
        filteredViews: filtered,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
        hasMore: response.hasMore,
        isLoadingMore: false,
        allCount: counts.$1,
        todayCount: counts.$2,
        thisWeekCount: counts.$3,
      ));
    } catch (_) {
      emit(currentState.copyWith(isLoadingMore: false));
    }
  }

  void _onFilterProfileViews(
    FilterProfileViewsEvent event,
    Emitter<ProfileViewsState> emit,
  ) {
    final currentState = state;
    if (currentState is ProfileViewsLoaded) {
      final newFilter = event.filter ?? currentState.selectedFilter;
      final newQuery = event.searchQuery ?? currentState.searchQuery;

      final filtered = _applyFilter(
        views: currentState.allViews,
        filter: newFilter,
        searchQuery: newQuery,
      );

      emit(currentState.copyWith(
        filteredViews: filtered,
        selectedFilter: newFilter,
        searchQuery: newQuery,
      ));
    }
  }

  (int, int, int) _calculateCounts(List<ProfileViewItemEntity> views) {
    final now = DateTime.now();
    int all = views.length;
    int today = 0;
    int thisWeek = 0;

    for (final item in views) {
      if (item.viewedAt != null) {
        final diff = now.difference(item.viewedAt!);
        if (diff.inHours < 24) today++;
        if (diff.inDays < 7) thisWeek++;
      }
    }
    return (all, today, thisWeek);
  }

  List<ProfileViewItemEntity> _applyFilter({
    required List<ProfileViewItemEntity> views,
    required String filter,
    required String searchQuery,
  }) {
    final now = DateTime.now();
    final query = searchQuery.trim().toLowerCase();
    final filterLower = filter.toLowerCase();

    return views.where((item) {
      final viewer = item.viewer;

      bool matchesSearch = query.isEmpty ||
          viewer.name.toLowerCase().contains(query) ||
          (viewer.companyName?.toLowerCase().contains(query) ?? false) ||
          (viewer.city?.toLowerCase().contains(query) ?? false) ||
          (viewer.industry?.toLowerCase().contains(query) ?? false) ||
          (viewer.designation?.toLowerCase().contains(query) ?? false);

      if (!matchesSearch) return false;

      if (filterLower.contains('today')) {
        if (item.viewedAt == null) return false;
        return now.difference(item.viewedAt!).inHours < 24;
      } else if (filterLower.contains('week')) {
        if (item.viewedAt == null) return false;
        return now.difference(item.viewedAt!).inDays < 7;
      }

      return true;
    }).toList();
  }
}
