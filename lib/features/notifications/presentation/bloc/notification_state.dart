import 'package:equatable/equatable.dart';
import '../../domain/entities/notification_item.dart';

abstract class NotificationState extends Equatable {
  const NotificationState();
  @override
  List<Object?> get props => [];
}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class NotificationsLoaded extends NotificationState {
  final List<NotificationItem> notifications;
  final int currentPage;
  final bool hasMore;
  final bool isFetchingMore;

  const NotificationsLoaded({
    required this.notifications,
    this.currentPage = 1,
    this.hasMore = false,
    this.isFetchingMore = false,
  });

  NotificationsLoaded copyWith({
    List<NotificationItem>? notifications,
    int? currentPage,
    bool? hasMore,
    bool? isFetchingMore,
  }) {
    return NotificationsLoaded(
      notifications: notifications ?? this.notifications,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [
        notifications,
        currentPage,
        hasMore,
        isFetchingMore,
      ];
}

class NotificationError extends NotificationState {
  final String message;
  const NotificationError(this.message);
  @override
  List<Object?> get props => [message];
}

class NotificationActionSuccess extends NotificationState {
  final String message;
  const NotificationActionSuccess(this.message);
  @override
  List<Object?> get props => [message];
}

class NotificationActionError extends NotificationState {
  final String message;
  const NotificationActionError(this.message);
  @override
  List<Object?> get props => [message];
}
