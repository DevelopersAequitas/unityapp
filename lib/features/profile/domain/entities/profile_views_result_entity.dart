import 'package:equatable/equatable.dart';
import 'profile_view_item_entity.dart';

class ProfileViewsResultEntity extends Equatable {
  final int totalViews;
  final List<ProfileViewItemEntity> views;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  /// Free plan: server hides viewer names and returns only the count.
  final bool isLocked;

  const ProfileViewsResultEntity({
    required this.totalViews,
    required this.views,
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 20,
    this.total = 0,
    this.isLocked = false,
  });

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [
        totalViews,
        views,
        currentPage,
        lastPage,
        perPage,
        total,
        isLocked,
      ];
}
