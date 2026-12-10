import 'package:equatable/equatable.dart';
import '../../domain/entities/profile_view_item_entity.dart';

enum ProfileViewsStatus { initial, loading, success, failure }

class ProfileViewsState extends Equatable {
  final ProfileViewsStatus status;
  final List<ProfileViewItemEntity> views;
  final int totalViews;
  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;
  final String searchQuery;
  final String? errorMessage;
  final bool isLocked;

  const ProfileViewsState({
    this.status = ProfileViewsStatus.initial,
    this.views = const [],
    this.totalViews = 0,
    this.currentPage = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.searchQuery = '',
    this.errorMessage,
    this.isLocked = false,
  });

  List<ProfileViewItemEntity> get filteredViews {
    if (searchQuery.trim().isEmpty) return views;
    final q = searchQuery.toLowerCase().trim();
    return views.where((item) {
      final p = item.viewer;
      final name = p.displayName.toLowerCase();
      final company = (p.companyName ?? '').toLowerCase();
      final category = (p.category ?? '').toLowerCase();
      final city = (p.city ?? '').toLowerCase();
      final designation = (p.designation ?? '').toLowerCase();
      return name.contains(q) ||
          company.contains(q) ||
          category.contains(q) ||
          city.contains(q) ||
          designation.contains(q);
    }).toList();
  }

  ProfileViewsState copyWith({
    ProfileViewsStatus? status,
    List<ProfileViewItemEntity>? views,
    int? totalViews,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    String? searchQuery,
    String? errorMessage,
    bool? isLocked,
  }) {
    return ProfileViewsState(
      status: status ?? this.status,
      views: views ?? this.views,
      totalViews: totalViews ?? this.totalViews,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  @override
  List<Object?> get props => [
        status,
        views,
        totalViews,
        currentPage,
        hasMore,
        isLoadingMore,
        searchQuery,
        errorMessage,
        isLocked,
      ];
}
