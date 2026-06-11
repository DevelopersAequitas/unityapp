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
      final unreadOnly = notifications.where((n) => !n.isRead).toList();
      emit(NotificationsLoaded(unreadOnly));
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
    }

    try {
      await markAllNotificationsAsReadUseCase.execute();
      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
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
    }

    try {
      await markNotificationAsReadUseCase.execute(event.id);
      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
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
      final unreadOnly = currentNotifications.where((n) => !n.isRead).toList();
      emit(NotificationsLoaded(unreadOnly));
      return;
    }

    try {
      await Future.wait(
        toMark.map((n) => markNotificationAsReadUseCase.execute(n.id)),
      );

      // Re-fetch to update UI
      final notifications = await getNotificationsUseCase.execute();
      final unreadOnly = notifications.where((n) => !n.isRead).toList();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(NotificationsLoaded(unreadOnly));
    } catch (e) {
      emit(NotificationActionError(_getUserFriendlyErrorMessage(e)));
      final unreadOnly = currentNotifications.where((n) => !n.isRead).toList();
      emit(NotificationsLoaded(unreadOnly));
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
    }

    try {
      await clearAllNotificationsUseCase.execute();

      // Signal HomeBloc to refresh counts
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));

      emit(const NotificationsLoaded([]));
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
      NotificationBadgeHelper.updateBadgeCount(nextState.notifications.length);
    }
  }
}
