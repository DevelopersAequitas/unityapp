import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';

abstract class ProfileViewsState {
  const ProfileViewsState();
}

class ProfileViewsInitial extends ProfileViewsState {
  const ProfileViewsInitial();
}

class ProfileViewsLoading extends ProfileViewsState {
  const ProfileViewsLoading();
}

class ProfileViewsLoaded extends ProfileViewsState {
  final int totalViews;
  final List<ProfileViewItemEntity> allViews;
  final List<ProfileViewItemEntity> filteredViews;
  final String selectedFilter;
  final String searchQuery;
  final int allCount;
  final int todayCount;
  final int thisWeekCount;
  final int currentPage;
  final int lastPage;
  final bool hasMore;
  final bool isLoadingMore;

  const ProfileViewsLoaded({
    required this.totalViews,
    required this.allViews,
    required this.filteredViews,
    required this.selectedFilter,
    required this.searchQuery,
    required this.allCount,
    required this.todayCount,
    required this.thisWeekCount,
    this.currentPage = 1,
    this.lastPage = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  ProfileViewsLoaded copyWith({
    int? totalViews,
    List<ProfileViewItemEntity>? allViews,
    List<ProfileViewItemEntity>? filteredViews,
    String? selectedFilter,
    String? searchQuery,
    int? allCount,
    int? todayCount,
    int? thisWeekCount,
    int? currentPage,
    int? lastPage,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return ProfileViewsLoaded(
      totalViews: totalViews ?? this.totalViews,
      allViews: allViews ?? this.allViews,
      filteredViews: filteredViews ?? this.filteredViews,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      allCount: allCount ?? this.allCount,
      todayCount: todayCount ?? this.todayCount,
      thisWeekCount: thisWeekCount ?? this.thisWeekCount,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class ProfileViewsError extends ProfileViewsState {
  final String message;
  const ProfileViewsError(this.message);
}
