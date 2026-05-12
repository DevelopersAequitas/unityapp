import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/notification_usecases.dart';
import 'notification_event.dart';
import 'notification_state.dart';
import 'package:unity/services/event_bus_service.dart';
import '../../domain/entities/notification_item.dart';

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
      final unreadOnly = notifications.where((n) => !n.isRead).toList();
      emit(NotificationsLoaded(unreadOnly));
    } catch (e) {
      emit(NotificationError(e.toString()));
    }
  }

  Future<void> _onMarkAllAsRead(
    MarkAllNotificationsAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      await markAllNotificationsAsReadUseCase.execute();
      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
    } catch (e) {
      // Silently handle error
    }
  }

  Future<void> _onMarkAsRead(
    MarkNotificationAsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      await markNotificationAsReadUseCase.execute(event.id);
      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
    } catch (e) {
      // Silently handle error or emit error
    }
  }

  Future<void> _onMarkByChatId(
    MarkNotificationsByChatIdEvent event,
    Emitter<NotificationState> emit,
  ) async {
    List<NotificationItem> currentNotifications = [];

    if (state is NotificationsLoaded) {
      currentNotifications = (state as NotificationsLoaded).notifications;
    } else {
      try {
        currentNotifications = await getNotificationsUseCase.execute();
      } catch (_) {
        return;
      }
    }

    final toMark = currentNotifications.where((n) {
      final chatId = n.payload['chat_id']?.toString();
      return !n.isRead && chatId == event.chatId;
    }).toList();

    if (toMark.isEmpty) {
      if (state is! NotificationsLoaded) {
        final unreadOnly = currentNotifications.where((n) => !n.isRead).toList();
        emit(NotificationsLoaded(unreadOnly));
      }
      return;
    }

    try {
      for (final n in toMark) {
        await markNotificationAsReadUseCase.execute(n.id);
      }

      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
    } catch (e) {
      // Silently handle
    }
  }

  Future<void> _onClearAll(
    ClearAllNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      await clearAllNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(const NotificationsLoaded([]));
      emit(const NotificationActionSuccess('Notifications cleared'));
    } catch (e) {
      emit(NotificationError(e.toString()));
    }
  }
}
