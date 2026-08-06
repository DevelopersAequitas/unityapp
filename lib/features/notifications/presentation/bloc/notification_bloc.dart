import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/notification_usecases.dart';
import 'notification_event.dart';
import 'notification_state.dart';
import 'package:unity/services/event_bus_service.dart';
import '../../domain/entities/notification_item.dart';
import 'package:unity/utils/notification_badge_helper.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final GetNotificationsUseCase getNotificationsUseCase;
  final MarkNotificationAsReadUseCase markNotificationAsReadUseCase;
  final MarkAllNotificationsAsReadUseCase markAllNotificationsAsReadUseCase;
  final ClearAllNotificationsUseCase clearAllNotificationsUseCase;

  NotificationBloc({
    required this.getNotificationsUseCase,
    required this.markNotificationAsReadUseCase,
    required this.markAllNotificationsAsReadUseCase,
    required this.clearAllNotificationsUseCase,
  }) : super(NotificationInitial()) {
    on<FetchNotificationsEvent>(_onFetchNotifications);
    on<LoadMoreNotificationsEvent>(_onLoadMoreNotifications);
    on<MarkNotificationAsReadEvent>(_onMarkAsRead);
    on<MarkAllNotificationsAsReadEvent>(_onMarkAllAsRead);
    on<MarkNotificationsByChatIdEvent>(_onMarkByChatId);
    on<ClearAllNotificationsEvent>(_onClearAll);
  }

  Future<void> _onFetchNotifications(
    FetchNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    if (state is! NotificationsLoaded || event.isRefresh) {
      emit(NotificationLoading());
    }
    try {
      final res = await getNotificationsUseCase.execute(page: 1, limit: 20);
      emit(
        NotificationsLoaded(
          notifications: res.items,
          currentPage: res.pagination.currentPage,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      if (state is! NotificationsLoaded) {
        emit(NotificationError(_getUserFriendlyErrorMessage(e)));
      }
    }
  }

  Future<void> _onLoadMoreNotifications(
    LoadMoreNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is! NotificationsLoaded) return;
    if (currentState.isFetchingMore || !currentState.hasMore) return;

    emit(currentState.copyWith(isFetchingMore: true));

    final nextPage = currentState.currentPage + 1;
    try {
      final res = await getNotificationsUseCase.execute(
        page: nextPage,
        limit: 20,
      );

      final existingIds = currentState.notifications.map((n) => n.id).toSet();
      final newItems =
          res.items.where((n) => !existingIds.contains(n.id)).toList();
      final updatedNotifications = [
        ...currentState.notifications,
        ...newItems,
      ];

      emit(
        NotificationsLoaded(
          notifications: updatedNotifications,
          currentPage: res.pagination.currentPage > nextPage
              ? res.pagination.currentPage
              : nextPage,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      emit(currentState.copyWith(isFetchingMore: false));
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
    }
  }

  Future<void> _onMarkAllAsRead(
    MarkAllNotificationsAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    int page = 1;
    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      page = currentState.currentPage;
      // Optimistic update: mark all as read locally
      final updated = currentNotifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      emit(currentState.copyWith(notifications: updated));
    }

    try {
      await markAllNotificationsAsReadUseCase.execute();
      final fetchLimit = currentNotifications.isNotEmpty
          ? currentNotifications.length
          : 20;
      final res = await getNotificationsUseCase.execute(
        page: 1,
        limit: fetchLimit,
      );

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(
        NotificationsLoaded(
          notifications: res.items,
          currentPage: page,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      if (currentNotifications.isNotEmpty) {
        emit(
          NotificationsLoaded(
            notifications: currentNotifications,
            currentPage: page,
          ),
        );
      }
    }
  }

  Future<void> _onMarkAsRead(
    MarkNotificationAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    int page = 1;
    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      page = currentState.currentPage;
      // Optimistic update: immediately mark target notification as read
      final updated = currentNotifications.map((n) {
        if (n.id == event.id) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
      emit(currentState.copyWith(notifications: updated));
    }

    try {
      await markNotificationAsReadUseCase.execute(event.id);
      final fetchLimit = currentNotifications.isNotEmpty
          ? currentNotifications.length
          : 20;
      final res = await getNotificationsUseCase.execute(
        page: 1,
        limit: fetchLimit,
      );

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(
        NotificationsLoaded(
          notifications: res.items,
          currentPage: page,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      if (currentNotifications.isNotEmpty) {
        emit(
          NotificationsLoaded(
            notifications: currentNotifications,
            currentPage: page,
          ),
        );
      }
    }
  }

  Future<void> _onMarkByChatId(
    MarkNotificationsByChatIdEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    int page = 1;

    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      page = currentState.currentPage;
      // Optimistic update: mark matching chat notifications as read
      final updated = currentNotifications.map((n) {
        final chatId = n.payload['chat_id']?.toString();
        if (chatId == event.chatId) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
      emit(currentState.copyWith(notifications: updated));
    } else {
      try {
        final res = await getNotificationsUseCase.execute(page: 1, limit: 20);
        currentNotifications = res.items;
      } catch (e) {
        emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
        return;
      }
    }

    final toMark = currentNotifications.where((n) {
      final chatId = n.payload['chat_id']?.toString();
      return !n.isRead && chatId == event.chatId;
    }).toList();

    if (toMark.isEmpty) {
      emit(
        NotificationsLoaded(
          notifications: currentNotifications,
          currentPage: page,
        ),
      );
      return;
    }

    try {
      await Future.wait(
        toMark.map((n) => markNotificationAsReadUseCase.execute(n.id)),
      );

      final fetchLimit = currentNotifications.isNotEmpty
          ? currentNotifications.length
          : 20;
      final res = await getNotificationsUseCase.execute(
        page: 1,
        limit: fetchLimit,
      );

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(
        NotificationsLoaded(
          notifications: res.items,
          currentPage: page,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      emit(
        NotificationsLoaded(
          notifications: currentNotifications,
          currentPage: page,
        ),
      );
    }
  }

  Future<void> _onClearAll(
    ClearAllNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      // Optimistic update: clear notifications locally immediately
      emit(
        const NotificationsLoaded(
          notifications: [],
          currentPage: 1,
          hasMore: false,
          isFetchingMore: false,
        ),
      );
    }

    try {
      await clearAllNotificationsUseCase.execute();
      final res = await getNotificationsUseCase.execute(page: 1, limit: 20);

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(
        NotificationsLoaded(
          notifications: res.items,
          currentPage: res.pagination.currentPage,
          hasMore: res.hasMore,
          isFetchingMore: false,
        ),
      );
      emit(const NotificationActionSuccess('All notifications cleared'));
    } catch (e) {
      final userFriendlyMsg = _getUserFriendlyErrorMessage(e);
      emit(NotificationActionError(userFriendlyMsg));
      if (currentNotifications.isNotEmpty) {
        emit(NotificationsLoaded(notifications: currentNotifications));
      } else {
        emit(NotificationError(userFriendlyMsg));
      }
    }
  }

  String _getUserFriendlyErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('socketexception') ||
        errorStr.contains('network') ||
        errorStr.contains('connection') ||
        errorStr.contains('failed host lookup')) {
      return 'Network connection error. Please check your internet connection.';
    }
    if (errorStr.contains('404') ||
        errorStr.contains('not found') ||
        errorStr.contains('could not be found')) {
      return 'Service temporarily unavailable. Please try again later.';
    }
    if (errorStr.contains('timeout') || errorStr.contains('timed out')) {
      return 'Request timed out. Please check your network and try again.';
    }
    if (errorStr.contains('unauthorized') || errorStr.contains('401')) {
      return 'Session expired. Please log in again.';
    }

    // Strip "Exception: " prefix
    String msg = error.toString();
    if (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length);
    }
    if (msg.startsWith('Exception:')) {
      msg = msg.substring('Exception:'.length);
    }
    return msg;
  }

  @override
  void onChange(Change<NotificationState> change) {
    super.onChange(change);
    final nextState = change.nextState;
    if (nextState is NotificationsLoaded) {
      final unreadCount =
          nextState.notifications.where((n) => !n.isRead).length;
      NotificationBadgeHelper.updateBadgeCount(unreadCount);
    }
  }
}
