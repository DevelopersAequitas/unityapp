import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/notification_usecases.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final GetNotificationsUseCase getNotificationsUseCase;
  final MarkNotificationAsReadUseCase markNotificationAsReadUseCase;
  final ClearAllNotificationsUseCase clearAllNotificationsUseCase;

  NotificationBloc({
    required this.getNotificationsUseCase,
    required this.markNotificationAsReadUseCase,
    required this.clearAllNotificationsUseCase,
  }) : super(NotificationInitial()) {
    on<FetchNotificationsEvent>(_onFetchNotifications);
    on<MarkNotificationAsReadEvent>(_onMarkAsRead);
    on<ClearAllNotificationsEvent>(_onClearAll);
  }

  Future<void> _onFetchNotifications(
    FetchNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      final notifications = await getNotificationsUseCase.execute();
      
      // Mark all unread notifications as read in the background
      for (final n in notifications) {
        if (!n.isRead) {
          // Fire and forget
          markNotificationAsReadUseCase.execute(n.id).catchError((_) {});
        }
      }
      
      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationError(e.toString()));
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
      emit(NotificationsLoaded(notifications));
    } catch (e) {
      // Silently handle error or emit error
    }
  }

  Future<void> _onClearAll(
    ClearAllNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      await clearAllNotificationsUseCase.execute();
      emit(const NotificationsLoaded([]));
      emit(const NotificationActionSuccess('Notifications cleared'));
    } catch (e) {
      emit(NotificationError(e.toString()));
    }
  }
}
