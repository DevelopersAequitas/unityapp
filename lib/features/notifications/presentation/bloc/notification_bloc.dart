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
    on<MarkNotificationAsReadEvent>(_onMarkAsRead);
    on<MarkAllNotificationsAsReadEvent>(_onMarkAllAsRead);
    on<MarkNotificationsByChatIdEvent>(_onMarkByChatId);
    on<ClearAllNotificationsEvent>(_onClearAll);
  }

  Future<void> _onFetchNotifications(
    FetchNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      final notifications = await getNotificationsUseCase.execute();
      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationError(_getUserFriendlyErrorMessage(e)));
    }
  }

  Future<void> _onMarkAllAsRead(
    MarkAllNotificationsAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      // Optimistic update: mark all as read locally
      final updated = currentNotifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      emit(NotificationsLoaded(updated));
    }

    try {
      await markAllNotificationsAsReadUseCase.execute();
      final notifications = await getNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      if (currentNotifications.isNotEmpty) {
        emit(NotificationsLoaded(currentNotifications));
      }
    }
  }

  Future<void> _onMarkAsRead(
    MarkNotificationAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];
    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      // Optimistic update: immediately mark target notification as read
      final updated = currentNotifications.map((n) {
        if (n.id == event.id) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
      emit(NotificationsLoaded(updated));
    }

    try {
      await markNotificationAsReadUseCase.execute(event.id);
      final notifications = await getNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      if (currentNotifications.isNotEmpty) {
        emit(NotificationsLoaded(currentNotifications));
      }
    }
  }

  Future<void> _onMarkByChatId(
    MarkNotificationsByChatIdEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    List<NotificationItem> currentNotifications = [];

    if (currentState is NotificationsLoaded) {
      currentNotifications = currentState.notifications;
      // Optimistic update: mark matching chat notifications as read
      final updated = currentNotifications.map((n) {
        final chatId = n.payload['chat_id']?.toString();
        if (chatId == event.chatId) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
      emit(NotificationsLoaded(updated));
    } else {
      try {
        currentNotifications = await getNotificationsUseCase.execute();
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
      emit(NotificationsLoaded(currentNotifications));
      return;
    }

    try {
      await Future.wait(
        toMark.map((n) => markNotificationAsReadUseCase.execute(n.id)),
      );

      final notifications = await getNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      emit(NotificationsLoaded(currentNotifications));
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
      // Optimistic update: mark all as read
      final updated = currentNotifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      emit(NotificationsLoaded(updated));
    }

    try {
      await clearAllNotificationsUseCase.execute();
      final notifications = await getNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(notifications));
      emit(const NotificationActionSuccess('All notifications marked as read'));
    } catch (e) {
      final userFriendlyMsg = _getUserFriendlyErrorMessage(e);
      emit(NotificationActionError(userFriendlyMsg));
      if (currentNotifications.isNotEmpty) {
        emit(NotificationsLoaded(currentNotifications));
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
